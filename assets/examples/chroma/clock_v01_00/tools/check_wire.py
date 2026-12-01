"""Independently decode actual Chroma vectors, including DP/AP posted reads.
Comments, capture labels, and generator packet declarations are not decoding inputs.
"""
import argparse
import hashlib
import json
import re
import struct
from pathlib import Path


def expand(text):
    header = re.search(r'HEADER\s+([^;]+);', text).group(1).strip().split(',')
    assert len(header) == 2 and len(set(header)) == 2
    vectors = []
    for line in text.splitlines():
        match = re.fullmatch(r'\s*(?:\w+:)?\*([01HLXK]{2})\*([^;]*);.*', line)
        if match:
            chars, suffix = match.groups()
            count = re.search(r'RPT\s+(\d+)', suffix)
            n = int(count[1]) if count else 1
            assert 0 < n <= 100000
            vectors.extend([chars] * n)
    assert vectors[0] == '00' and vectors[-1] == '01'
    return header, vectors


def decode(text):
    header, rows = expand(text)
    packets = []
    i = 8
    while i < len(rows) - 38:
        if rows[i:i+3] != ['1H', '1L', '1L']:
            i += 1
            continue
        pre = rows[i-8:i]
        if not all(row[0] == '1' and row[1] in '01' for row in pre):
            i += 1
            continue
        bits = [int(row[1]) for row in pre]
        assert bits[0] == 1 and bits[6:] == [0, 1]
        assert bits[5] == sum(bits[1:5]) % 2, 'request parity'
        ap, read, offset = bits[1], bits[2], bits[3]*4 + bits[4]*8
        if read:
            data = ''.join(row[1] for row in rows[i+3:i+36])
            assert len(data) == 33 and set(data) <= set('HLXK')
            assert rows[i+36] == '1X'
            packet = dict(ap=ap, read=read, offset=offset, symbols=data)
            i += 37
        else:
            assert rows[i+3:i+5] == ['1X', '10']
            data = rows[i+5:i+38]
            assert len(data) == 33 and all(row[0] == '1' and row[1] in '01' for row in data)
            number = sum(int(row[1]) << bit for bit, row in enumerate(data[:32]))
            assert number.bit_count() % 2 == int(data[-1][1]), 'write data parity'
            packet = dict(ap=ap, read=read, offset=offset, value=number)
            i += 38
        packets.append(packet)
    # Every K must be accounted for by one fully captured read response including parity.
    assert sum(row[1] == 'K' for row in rows) == sum(p.get('symbols', '').count('K') for p in packets)
    return header, rows, packets


def memory_trace(packets, initial_csw):
    selected, csw, tar, pending = 0, initial_csw, None, None
    trace = []
    caps = []
    for p in packets:
        if not p['ap']:
            if not p['read']:
                if p['offset'] == 8:
                    selected = p['value']
                continue
            if p['offset'] == 12 and pending:
                if pending[0] == 'memory':
                    address = pending[1]
                    trace.append(dict(op='read', address=address, symbols=p['symbols']))
                if 'K' in p['symbols']:
                    caps.append(pending)
                pending = None
            elif 'K' in p['symbols']:
                caps.append(('DP', p['offset']))
            continue
        bank = selected & 0xF0
        if p['read']:
            assert pending is None, 'unconsumed AP posted read'
            assert set(p['symbols']) == {'X'}, 'AP posted result must not be mistaken for current data'
            if bank == 0 and p['offset'] == 12:
                assert tar is not None and (csw & 7) == 2
                pending = ('memory', tar)
                if (csw >> 4) & 3 == 1:
                    tar += 4
            else:
                pending = ('AP', (selected >> 24, bank | p['offset']))
        elif bank == 0:
            if p['offset'] == 0:
                csw = p['value']
            elif p['offset'] == 4:
                tar = p['value']
            elif p['offset'] == 12:
                assert tar is not None and (csw & 7) == 2
                trace.append(dict(op='write', address=tar, value=p['value']))
                if (csw >> 4) & 3 == 1:
                    tar += 4
    assert pending is None
    return trace, caps


def validate(folder):
    manifest = json.loads((folder / 'manifest.json').read_text())
    reports = []
    for entry in manifest['patterns']:
        path = folder / entry['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == entry['sha256']
        text = path.read_bytes().decode('gb18030')
        header, rows, packets = decode(text)
        assert header == entry['pins']
        assert len(packets) == len(entry['packets'])
        for actual, wanted in zip(packets, entry['packets']):
            for field in ['ap', 'read', 'offset', 'value' if not actual['read'] else 'symbols']:
                assert actual[field] == wanted[field], (entry['name'], field)
        trace, caps = memory_trace(packets, manifest['configuration']['csw'])
        assert len(trace) == len(entry['memory_ops'])
        for actual, wanted in zip(trace, entry['memory_ops']):
            assert actual['op'] == wanted['op'] and actual['address'] == wanted['address']
            if actual['op'] == 'write':
                assert actual['value'] == wanted['value']
            elif wanted['capture']:
                assert actual['symbols'] == 'K'*33
            else:
                for bit in range(32):
                    expected = ('H' if wanted['value'] & (1 << bit) else 'L') if wanted['mask'] & (1 << bit) else 'X'
                    assert actual['symbols'][bit] == expected
        assert entry['capture_bits'] == len(caps)*33 == sum(r[1] == 'K' for r in rows)
        assert len(entry['captures']) == len(caps)
        for spec, actual in zip(entry['captures'], caps):
            if spec['address'] is not None:
                assert actual == ('memory', spec['address'])
        writes = [op for op in trace if op['op'] == 'write']
        assert not any(0x08000000 <= op['address'] < 0x20000000 or
                       0x40022000 <= op['address'] <= 0x400220FF for op in writes), 'Flash/OTP/controller write'
        if entry['phase'] in ['attach', 'snapshot', 'optional']:
            assert not writes, 'target memory unexpectedly changed'
        if entry['name'] == 'M33_06_CORE_CAP':
            assert all(w['address'] == 0xE000EDF4 and not w['value'] & 0x10000 for w in writes)
            # Each DCRDR read is preceded by a DHCSR check of both HALT and REGRDY.
            for index, op in enumerate(trace):
                if op['op']=='read' and op['address']==0xE000EDF8:
                    assert trace[index-1]['address']==0xE000EDF0
                    assert trace[index-1]['symbols'][16:18]=='HH'
        if entry['name'] == 'M33_10_RESET_CATCH':
            reset_index = next(i for i, op in enumerate(trace) if op['op']=='write' and op['address']==0xE000ED0C)
            first = next(op for op in trace[reset_index+1:] if op['op']=='read' and op['address']==0xE000EDF0)
            assert first['symbols'][25]=='H' and first['symbols'][17]=='H', 'sticky RESET_ST checked too late'
        if entry['name'] == 'M33_11_RAM_LOAD':
            assert all(0x2000B000 <= op['address'] < 0x2000B108 for op in writes)
        if entry['name'] == 'M33_13_RAM_RUN':
            check = next(op for op in trace if op['op']=='read' and op['address']==0x2000B100)
            value = sum((ch=='H') << bit for bit,ch in enumerate(check['symbols'][:32]))
            assert value==0x33A55A33 and set(check['symbols'][:32]) <= {'H','L'}
        reports.append(dict(name=entry['name'], packets=len(packets), vectors=len(rows),
                            captured_words=len(caps), target_writes=len(writes), result='PASS'))
    return reports


def mutation_tests(folder):
    text=(folder/'M33_11_RAM_LOAD.pat').read_text()
    _,rows,packets=decode(text)
    # Locate the physical parity vector of a write independently, corrupt it, and reject it.
    ack = next(i for i in range(8,len(rows)-38) if rows[i:i+5]==['1H','1L','1L','1X','10'])
    raw=list(rows)
    raw[ack+37]='11' if raw[ack+37]=='10' else '10'
    bad='HEADER\nPE5,PE3;\nSPM_PATTERN(bad) {\n'+'\n'.join(' *'+v+'*;' for v in raw)+'\n}\n'
    try:
        decode(bad)
    except AssertionError:
        pass
    else:
        raise AssertionError('decoder accepted corrupted write parity')
    # Captured AP response is stale and must never be used instead of RDBUFF.
    read = next(p for p in packets if p['ap'] and p['read'])
    assert set(read['symbols'])=={'X'}
    changed=[dict(p) for p in packets]
    next(p for p in changed if p['ap'] and p['read'])['symbols']='K'*33
    try:
        memory_trace(changed,0x03000002)
    except AssertionError:
        pass
    else:
        raise AssertionError('decoder accepted posted AP data as the requested result')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('folder',type=Path)
    args=parser.parse_args()
    reports=validate(args.folder)
    mutation_tests(args.folder)
    report=dict(patterns=reports, mutation_tests='PASS',
                actual_ATE_compilation='NOT RUN', hardware_test='NOT RUN')
    (args.folder/'validation.json').write_text(json.dumps(report,indent=2)+'\n')
    print(f'PASS: {len(reports)} PATs independently decoded; headers, parity, posted reads, capture offsets, operation order and write boundaries')

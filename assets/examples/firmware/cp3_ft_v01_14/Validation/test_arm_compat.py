"""Execute legacy frame adapters against the linked ARM image, not a Python protocol clone."""
import hashlib,json
from test_arm_phase1 import Machine,ROOT,AXF,IMAGE,RCC,error,hh

def check_output(m,source):
    assert not error(m) and not hh(m),hex(m.get(0x20000000))
    assert (m.get(RCC+0x14)>>24)&15==source
    assert (m.get(RCC+0x14)>>28)&15==14
    assert (m.get(0x48000000)>>16)&3==2
    assert m.get(0x48000020+4)&15==0
    assert m.get(0x20000000)&0xFF00 in (0x3100,0x3000)
    assert all(v&0xFF00!=0x3200 for a,n,v in m.writes if a==0x20000000)
    assert not any(a==RCC+0x24 for a,n,v in m.writes),'Non-PLL adapter wrote PLL configuration'

def test():
    reports=[]
    for trigger in (0x48000C0A,0x4800000D):
        for choice,hz in [(1,8000000),(2,16000000),(3,24000000),(4,48000000)]:
            m=Machine([1,9,choice],trigger=trigger)
            assert m.run()=='waiting_next' and m.received==3
            check_output(m,2)
            assert m.glob('SystemCoreClock')==hz
        m=Machine([1,9,1,2,3,4],trigger=trigger)
        assert m.run()=='waiting_next' and len(m.ready)==4 and m.received==6
        check_output(m,2)
    reports.append('09: all four legacy choices, continuous one-byte changes, FT PD10/PA13 triggers, PA8 /128, no final HH, no PLL config write PASS')
    for choice in (0,5,255):
        m=Machine([1,9,choice]);assert m.run()=='return' and error(m)==1 and not hh(m)
        assert (m.get(RCC+0x14)>>24)&15==0
    m=Machine([1,9,1],trigger=0x48000008);m.run();assert error(m) and not hh(m)
    m=Machine([1,9]);assert m.run()=='waiting_next' and len(m.ready)==0
    reports.append('09: invalid selector, PA8 trigger collision and incomplete frame cannot publish output-ready/PASS PASS')

    for selector,source in [(1,10),(2,11),(3,12)]:
        for hpre,p1,p2 in [(0,0,0),(15,7,7),(7,3,3)]:
            m=Machine([1,0x12,hpre,p1,p2,selector])
            assert m.run()=='waiting_restore'
            check_output(m,source)
            assert m.get(RCC+0x14)&0xF00==(hpre if hpre>=8 else 0)<<8
            assert m.get(RCC+0x14)&0x7000==(p1 if p1>=4 else 0)<<12
            assert m.get(RCC+0x18)&0x700==(p2 if p2>=4 else 0)<<8
            assert not m.restore_done
    # The first four-byte frame is held until the existing H5ms/L handshake.
    # After restoration a new four-byte frame is received, not an eight-byte 18 frame.
    m=Machine([1,0x12,15,7,7,3,0,0,0,1])
    assert m.run()=='waiting_restore' and m.received==10 and len(m.ready)==2
    check_output(m,10)
    assert m.glob('SystemCoreClock')==48000000 and m.get(RCC+0x14)&0x7F00==0 and m.get(RCC+0x18)&0x7700==0
    reports.append('12: HCLK/PCLK1/PCLK2, true maximum divisions, /1 aliases, H5ms/L then next four fields, no early restore or HH PASS')
    for args in [(16,0,0,1),(0,8,0,1),(0,0,8,1),(0,0,0,0),(0,0,0,4),(0,0,0,255)]:
        m=Machine([1,0x12]+list(args));assert m.run()=='return' and error(m)==1 and not hh(m)
        assert (m.get(RCC+0x14)>>24)&15==0
    m=Machine([1,0x12,15,7,7]);assert m.run()=='waiting_next' and len(m.ready)==0
    m=Machine([1,0x12,0,0,0,1],trigger=0x48000008);m.run();assert error(m) and not hh(m)
    m=Machine([1,0x12,15,0,0,1,0,0,0,1],fault='short_handshake')
    m.run();assert error(m)==1 and not hh(m) and len(m.ready)==1
    m=Machine([1,0x0A]);m.run();assert error(m) and not hh(m)
    reports.append('12: invalid width/source, incomplete frame, PA8 collision and short restore rejected; conflicting legacy PLL 0A remains unsupported PASS')
    return {'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,
            'scope':'Actual linked ARM common parser/dispatch/clock code; synthetic transport/registers. No ATE waveform, analog PLL or minimum-time verification.'}

if __name__=='__main__':
    result=test()
    (ROOT/'Validation/compat_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print('\n'.join(result['reports']))

"""仅打包本组，避免改动其他会话正在生成的ADC目录。"""
import hashlib
import json
import re
import zipfile
from pathlib import Path
from check_wire import decode

ROOT=Path(__file__).resolve().parents[1]
manifest=json.loads((ROOT/'manifest.json').read_text(encoding='utf-8'))
reports=[]
for entry in manifest['patterns']:
    path=ROOT/'pat'/entry['file']
    assert hashlib.sha256(path.read_bytes()).hexdigest()==entry['sha256']
    _,rows,_=decode(path.read_text(encoding='ascii'))
    reports.append(dict(pattern=entry['name'],expanded_vectors=len(rows),timeset='TS2',
                        period_ns=2000,nominal_ms=len(rows)*.002,sha256=entry['sha256']))
block='[PAT_RUNTIME_BEGIN]\nPAT名义运行时间：TS2=2000ns，实际向量含RPT展开。\nPAT | 向量数 | 时间(ms)\n'
block+='\n'.join(f"{r['pattern']} | {r['expanded_vectors']} | {r['nominal_ms']:.3f}" for r in reports)
block+='\n不含上下电、调用、ATE施压稳定及外部测量窗口；不是机台实测耗时。\n[PAT_RUNTIME_END]'
path=ROOT/'README.txt'
text=path.read_text(encoding='utf-8')
text=re.sub(r'\n*\[PAT_RUNTIME_BEGIN\].*?\[PAT_RUNTIME_END\]\n*','',text,flags=re.S)
path.write_text(text.rstrip()+'\n\n'+block+'\n',encoding='utf-8')
(ROOT/'PAT_RUNTIME.json').write_text(json.dumps(dict(basis='Actual expanded PAT vectors; TS2=2000ns',patterns=reports),indent=2)+'\n',encoding='utf-8')
files=sorted(f for f in ROOT.rglob('*') if f.is_file() and '__pycache__' not in f.parts and f.name!='SHA256SUMS.txt')
(ROOT/'SHA256SUMS.txt').write_text(''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.relative_to(ROOT).as_posix()+'\n' for f in files),encoding='utf-8')
files.append(ROOT/'SHA256SUMS.txt')
with zipfile.ZipFile(ROOT.with_suffix('.zip'),'w',zipfile.ZIP_DEFLATED) as archive:
    for f in files:
        archive.write(f,ROOT.name+'/'+f.relative_to(ROOT).as_posix())
with zipfile.ZipFile(ROOT.with_suffix('.zip')) as archive:
    assert archive.testzip() is None
    for f in files:
        assert archive.read(ROOT.name+'/'+f.relative_to(ROOT).as_posix())==f.read_bytes()
# 全局时间表只追加本组，不覆盖别的会话新项目。
summary=ROOT.parent/'README_PATTERN运行时间.txt'
old=summary.read_text(encoding='utf-8')
mark='[COMP_EXT_RUNTIME_BEGIN]'
old=re.sub(re.escape(mark)+r'.*?\[COMP_EXT_RUNTIME_END\]\n*','',old,flags=re.S)
summary.write_text(old.rstrip()+'\n\n'+mark+'\n'+block+'\n[COMP_EXT_RUNTIME_END]\n',encoding='utf-8')
print(f'PASS: {len(reports)} PAT timings, all ZIP members equal source; mode time {reports[1]["nominal_ms"]:.3f}ms, INIT {reports[0]["nominal_ms"]:.3f}ms.')

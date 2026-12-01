"""Real RTC/diagnostic/dispatch C; modeled registers/NVIC/time, not silicon proof."""
from pathlib import Path
import hashlib,json,subprocess
ROOT=Path(__file__).resolve().parents[1]
FW=ROOT/'Firmware/ATE_430_CP3_FT'
FIX=ROOT/'Validation/rtc_host'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(args):
    r=subprocess.run(list(map(str,args)),capture_output=True)
    out=(r.stdout+r.stderr).decode('utf-8',errors='replace')
    assert r.returncode==0,out
    return out
reports=[]
for baseline in (True,False):
    source=FIX/'v08_ate_rtc_430.c' if baseline else FW/'Src/ate_rtc_430.c'
    output=ROOT/'Build'/('rtc_v08_reproduction.exe' if baseline else 'rtc_v09_regression.exe')
    # Board declarations are unused by RTC dispatch; omit the ARM-only CMSIS include.
    args=['D:/visual/mingw64/bin/gcc.exe','-std=c99','-Wall','-Wextra','-Werror','-DATE_BOARD_430_H','-DATE430_HOST_TEST','-DATE430_RTC_POLL_LIMIT=128']
    if baseline:args.append('-DBASELINE_BUG_PROOF')
    for inc in (FW/'Inc',ROOT/'Firmware/ATE_Common/Inc',FIX):args+=['-I',str(inc)]
    args += [FIX/'test_rtc_430.c',source,FW/'Src/ate_diag_430.c',FW/'Src/ate_dispatch_430.c','-o',output]
    build=run(args)
    assert not build.strip(),build
    out=run([output])
    (output.with_suffix('.log')).write_text(out,encoding='utf-8')
    reports.append({'baseline':baseline,'result':'PASS','RTC_source_sha256':sha(source),'stdout':out.strip(),'command':list(map(str,args))})
report={'result':'PASS','test_kind':'host real-C regression, hardware timing/NVIC modeled',
        'AXF_sha256':sha(FW/'Output/PCD102_CP3_FT_V01_14_DAC_RM.axf'),
        'cases':reports,'hardware_status':'NOT_TESTED'}
(ROOT/'Validation/rtc_host_regression.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
for r in reports:print(r['stdout'])

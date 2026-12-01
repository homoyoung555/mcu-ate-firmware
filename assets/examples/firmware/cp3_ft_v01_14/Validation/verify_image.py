"""Check package/source identities, HEX/AXF load bytes, IRQ vectors and physical RAM bounds."""
from pathlib import Path
import hashlib,json,struct
import xml.etree.ElementTree as E

ROOT=Path(__file__).resolve().parents[1]
def sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def verify():
    manifest=json.loads((ROOT/'MANIFEST.json').read_text(encoding='utf-8'))
    for rel,digest in manifest['compiled_inputs_sha256'].items():assert sha(ROOT/rel)==digest,rel
    hexfile=ROOT/manifest['HEX'];axf=ROOT/manifest['AXF'];blob=axf.read_bytes()
    h=struct.unpack_from('<16sHHIIIIIHHHHHH',blob);assert h[0][:7]==b'\x7fELF\x01\x01\x01' and h[2]==40
    am={}
    for i in range(h[10]):
        p=struct.unpack_from('<8I',blob,h[5]+i*h[9])
        if p[0]==1 and 0x08000000<=p[3]<0x08040000:am.update({p[3]+i:b for i,b in enumerate(blob[p[1]:p[1]+p[4]])})
    hm={};base=0;eof=False
    for line in hexfile.read_text().splitlines():
        b=bytes.fromhex(line[1:]);assert line[0]==':' and sum(b)%256==0
        count=b[0];address=int.from_bytes(b[1:3],'big');kind=b[3];data=b[4:4+count]
        if kind==0:hm.update({base+address+i:v for i,v in enumerate(data)})
        elif kind==1:eof=True
        elif kind==2:base=int.from_bytes(data,'big')<<4
        elif kind==4:base=int.from_bytes(data,'big')<<16
        else:assert kind in (3,5)
    assert eof and am==hm and min(hm)==0x08000000 and max(hm)<0x08020000
    sections=[struct.unpack_from('<10I',blob,h[6]+i*h[11]) for i in range(h[12])]
    sn=sections[h[13]];strings=blob[sn[4]:sn[4]+sn[5]]
    named={strings[s[0]:strings.index(b'\0',s[0])].decode():s for s in sections}
    diag=named['RW_ATE_DIAG'];assert diag[1]==8 and diag[3]==0x20000000 and diag[5]==4
    ram=[(s[3],s[5]) for s in sections if s[2]&2 and 0x20000000<=s[3]<0x30000000]
    assert all(a+n<=0x20008000 for a,n in ram)
    symbols={}
    for s in sections:
        if s[1]!=2:continue
        st=sections[s[6]];table=blob[st[4]:st[4]+st[5]]
        for pos in range(s[4],s[4]+s[5],s[9]):
            name,value,size,info,other,index=struct.unpack_from('<IIIBBH',blob,pos)
            if name:symbols[table[name:table.index(b'\0',name)].decode()]=value
    def word(a):return int.from_bytes(bytes(hm[a+i] for i in range(4)),'little')
    assert 0x20000008<word(0x08000000)<=0x20008000 and word(0x08000000)%8==0
    assert word(0x08000004)==symbols['Reset_Handler']
    vectors={3:'RTC_IRQHandler',7:'EXTI0_IRQHandler',8:'EXTI1_IRQHandler',9:'EXTI2_IRQHandler',10:'EXTI3_IRQHandler',
             11:'EXTI4_IRQHandler',12:'EXTI9_5_IRQHandler',13:'EXTI15_10_IRQHandler',50:'LPTIM_IRQHandler'}
    for irq,name in vectors.items():assert word(0x08000000+(irq+16)*4)==symbols[name],name
    project=ROOT/manifest['project'];t=E.parse(project).find('./Targets/Target');assert t.findtext('TargetName')=='PCD102_CP3_FT'
    defines=t.findtext('./TargetOption/TargetArmAds/Cads/VariousControls/Define')
    assert 'ATE430_CP1_FIXED_CONFIG=0' in defines and 'ATE430_RESULT_ROUTE=1' in defines
    for node in t.findall('.//FileOption/FileArmAds/Cads/VariousControls/Define'):assert node.text==defines
    paths=[n.text for n in t.findall('./Groups/Group/Files/File/FilePath')]
    assert all((project.parent/p.replace('\\','/')).is_file() for p in paths)
    build=json.loads((ROOT/'Build/build_result.json').read_text(encoding='utf-8'))
    assert build['result']=='PASS' and build['warnings']==0 and build['source_files']==25
    log=(ROOT/'Build/compiler-build.log').read_text(encoding='utf-8-sig',errors='replace')
    assert 'error:' not in log.lower() and 'warning:' not in log.lower()
    adc=named['RW_ADC_RESULT'];assert adc[1]==8 and adc[3]==0x20006000 and adc[5]==96
    assert symbols['g_ate430_adc_result']==0x20006000
    assert named['RW_IRAM1'][3]+named['RW_IRAM1'][5]<=0x20006000
    for name in ('arm_regression.json','pvd_regression.json','compat_regression.json','hsi_startup_regression.json','hsi_async_dma_regression.json','adc_dma_regression.json','adc_internal_regression.json','power_run_regression.json','power_periph_regression.json','iwdg_full_regression.json','rtc_host_regression.json','pll_monitor_regression.json','comp_regression.json','dac_regression.json'):
        regression=json.loads((ROOT/'Validation'/name).read_text(encoding='utf-8'))
        assert regression['result']=='PASS' and regression['AXF_sha256']==sha(axf)
    assert 'ATE430_DacRun' in symbols and 'ATE430_DacOutputActive' in symbols
    assert 'ATE430_CompRun' in symbols and 'ATE430_CompOutputActive' in symbols
    assert 'ATE430_PowerRunClock' in symbols
    assert 'ATE430_PvdRun' in symbols
    assert 'ATE430_ClockLegacy' in symbols
    assert 'ATE430_HsiStartupRun' in symbols and 'ATE430_HsiStartupWindow' in symbols
    assert 'ATE430_HsiStartupStopped' in symbols
    hsi=next(f for f in t.findall('./Groups/Group/Files/File') if f.findtext('FileName')=='ate_hsi_startup_430.c')
    assert hsi.findtext('./FileOption/FileArmAds/Cads/Optim')=='3'
    assert '-O2' in hsi.findtext('./FileOption/FileArmAds/Cads/VariousControls/MiscControls')
    assert 0x20000008<=symbols['startup_reference'] and symbols['startup_reference']+128<=0x20008000
    assert symbols['startup_reference']%2==0 and 0x20000008<=symbols['startup_wake']<0x20008000
    for p in (ROOT/'FT配置示例').glob('*.bin'):assert p.stat().st_size==48 and p.read_bytes()[:4]==b'ATE1'
    report={'result':'PASS','HEX_sha256':sha(hexfile),'AXF_sha256':sha(axf),'Flash_bytes_identical':len(hm),
       'load_bounds':[hex(min(hm)),hex(max(hm)+1)],'initial_SP':hex(word(0x08000000)),
       'RAM_within_physical_SRAM1':[[hex(a),hex(a+n)] for a,n in ram],'diagnostic_UNINIT':[hex(diag[3]),diag[5]],
       'IRQ_vectors_checked':vectors,'compiled_inputs_checked':len(manifest['compiled_inputs_sha256']),
       'project_references_checked':len(paths),'Build_result':'Keil ARM Compiler6.7 direct: 0 errors, 0 warnings','ATE_hardware_status':'NOT_VERIFIED',
       'ADC_buffer_UNINIT':[hex(adc[3]),adc[5]],
       'IWDG_status':'CP1_V01_06_FIX_ADAPTED_WAITING_CP3_ATE'}
    return report

if __name__=='__main__':
    r=verify();(ROOT/'Validation/image_verification.json').write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(r,ensure_ascii=False,indent=2))

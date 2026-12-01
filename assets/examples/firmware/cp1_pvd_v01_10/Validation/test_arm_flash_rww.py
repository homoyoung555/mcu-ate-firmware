"""Execute actual V01_04 Flash/RWW code with inherited busy/fault models."""
from pathlib import Path
import hashlib,json
import flash_fixture as base
from flash_fixture import Image,Machine,UC_ARM_REG_R0,UC_ARM_REG_R1
ROOT=Path(__file__).resolve().parents[1]
REPORT=[]
def test_flash():
    image=Image(ROOT/'Firmware/ATE_430_CP1_PVD_V01_10_20261127/Output/CP1_PVD_SWEEP_V01_10.axf')
    for rww,condition,mhz in [(0,1,160),(0,2,192),(1,0,144)]:
        m=Machine(image)
        m.uc.reg_write(UC_ARM_REG_R0,rww);m.uc.reg_write(UC_ARM_REG_R1,condition)
        m.put(image.addr('g_ate430_diag_word'),0)
        assert m.run('ATE430_Cp1Flash')=='return'
        assert m.uc.reg_read(UC_ARM_REG_R0)==1,hex(m.get(0x20000000))
        assert m.get(image.addr('SystemCoreClock'))==mhz*1000000
        assert len(m.operations)==33 and m.operations[0]==('erase',0x0803E000)
        assert [a for k,a in m.operations[1:]]==list(range(0x0803E000,0x08040000,256))
        assert m.get(0x40022014)&0x80000000
        expected=bytes(m.uc.mem_read(image.addr('flash_data'),512))*16
        assert bytes(m.uc.mem_read(0x0803E000,8192))==expected
        REPORT.append(f'Flash rww={rww} condition={condition}: {mhz}MHz, one 8KB erase + 32 pages + full compare PASS')
    for fault,error in [('no_busy',8),('boundary_only',8),('rww_mismatch',5),('cache_stuck',9),('flash_error',10)]:
        m=Machine(image,fault=fault)
        m.uc.reg_write(UC_ARM_REG_R0,1);m.uc.reg_write(UC_ARM_REG_R1,0)
        m.put(image.addr('g_ate430_diag_word'),0)
        m.run('ATE430_Cp1Flash')
        assert m.uc.reg_read(UC_ARM_REG_R0)==0 and m.get(0x20000000)&255==error,(fault,hex(m.get(0x20000000)))
    REPORT.append('RWW no BUSY/boundary-only/mismatch/cache-stuck/controller-error injection PASS')


if __name__=='__main__':
    test_flash()
    axf=ROOT/'Firmware/ATE_430_CP1_PVD_V01_10_20261127/Output/CP1_PVD_SWEEP_V01_10.axf'
    result={'result':'PASS','AXF_sha256':hashlib.sha256(axf.read_bytes()).hexdigest(),'reports':REPORT,'hardware':'NOT_RUN'}
    (ROOT/'Validation/flash_rww_regression.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('\n'.join(REPORT))

"""Build the saved Keil target using its installed ARM6.7 tools, without UV4 UI/download."""
from pathlib import Path
import json,shlex,subprocess,sys,time
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parent
PROJECT=ROOT/'Firmware/ATE_430_CP1_PVD_V01_10_20261127/MDK-ARM/PCD102_ATE_430.uvprojx'
CWD=PROJECT.parent
TOOLS=Path('D:/Keil5/ARM/ARMCLANG/bin')
BUILD=ROOT/'Build';BUILD.mkdir(exist_ok=True)
OUT=CWD.parent/'Output';OUT.mkdir(exist_ok=True)
BASE='CP1_PVD_SWEEP_V01_10'
log=[];commands=[]
def rel(p):return str(Path(p).relative_to(ROOT))
def run(args,output=None):
    commands.append([str(a) for a in args]);r=subprocess.run(args,cwd=CWD,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    text=r.stdout.decode('utf-8',errors='replace');log.append(subprocess.list2cmdline([str(a) for a in args])+'\n'+text)
    (BUILD/'compiler-build.log').write_text('\n'.join(log),encoding='utf-8')
    if r.returncode:print(text);raise RuntimeError(f'Tool failed ({r.returncode}): {args[0]}')
    if 'warning:' in text.lower() or 'Warning:' in text:raise RuntimeError('Warnings must be resolved before delivery')
    if output is not None:Path(output).write_text(text,encoding='utf-8')
    return text

x=ET.parse(PROJECT);t=x.find('./Targets/Target');assert t.findtext('TargetName')=='PCD102_ATE_430_CP_PD10_PC1'
c=t.find('./TargetOption/TargetArmAds/Cads');defines=c.findtext('./VariousControls/Define').split(',')
assert 'ATE430_CP1_FIXED_CONFIG=1' in defines and 'ATE430_RESULT_ROUTE=4' in defines
includes=c.findtext('./VariousControls/IncludePath').split(';')
objects=[]
for f in t.findall('./Groups/Group/Files/File'):
    if f.findtext('./FileOption/CommonProperty/IncludeInBuild')=='0':continue
    source=f.findtext('FilePath');kind=f.findtext('FileType')
    if kind not in ('1','2'):continue
    src=Path(source.replace('\\','/'));obj='../Output/'+src.stem+'.o';objects.append(obj)
    if kind=='1':
        override=f.find('./FileOption/FileArmAds/Cads')
        chosen=override if override is not None else c
        assert (chosen.findtext('./VariousControls/Define') or c.findtext('./VariousControls/Define'))==','.join(defines), 'Per-file configuration differs from target'
        assert (chosen.findtext('./VariousControls/IncludePath') or c.findtext('./VariousControls/IncludePath')).split(';')==includes
        optim=chosen.findtext('Optim')
        if optim is None or optim=='0':optim=c.findtext('Optim')
        opt={'1':'-O0','2':'-O1','3':'-O2','4':'-O3','5':'-Os'}.get(optim,'-O0')
        misc=chosen.findtext('./VariousControls/MiscControls') or c.findtext('./VariousControls/MiscControls') or ''
        args=[TOOLS/'armclang.exe','--target=arm-arm-none-eabi','-mcpu=cortex-m33','-mfloat-abi=soft',opt,'-g',
              '-ffunction-sections','-fdata-sections','-fshort-enums','-fshort-wchar']
        args += shlex.split(misc)
        args += ['-D'+v for v in defines if v]
        for inc in includes:args += ['-I',inc]
        args += ['-c',source,'-o',obj]
    else:
        args=[TOOLS/'armasm.exe','--cpu','Cortex-M33','--apcs=interwork','--pd','__MICROLIB SETA 1','--debug',source,'-o',obj]
    run(args)
axf='../Output/'+BASE+'.axf'
run([TOOLS/'armlink.exe','--cpu','Cortex-M33','--library_type=microlib','--entry','Reset_Handler',
     '--scatter',t.findtext('./TargetOption/TargetArmAds/LDads/ScatterFile'),
     '--map','--symbols','--xref','--info=sizes','--list','../Output/'+BASE+'.map',
     '--output',axf]+objects)
run([TOOLS/'fromelf.exe','--i32combined','--output','../Output/'+BASE+'.hex',axf])
run([TOOLS/'fromelf.exe','--text','-c',axf],BUILD/'disassembly.txt')
(BUILD/'commands.json').write_text(json.dumps(commands,indent=2),encoding='utf-8')
(BUILD/'build_result.json').write_text(json.dumps({'result':'PASS','target':'PCD102_ATE_430_CP_PD10_PC1','compiler':'ARM Compiler6.7 installed toolchain','source_files':len(objects),'warnings':0,'method':'direct ARM tools from saved Keil target','firmware_downloaded':False},indent=2),encoding='utf-8')
print(f'PASS: {len(objects)} source files, zero errors/warnings; '+str(OUT/(BASE+'.hex')))

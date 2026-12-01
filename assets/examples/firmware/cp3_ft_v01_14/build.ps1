param([string]$UV4='D:\Keil5\UV4\UV4.exe')
$ErrorActionPreference='Stop'
$candidateProject=Join-Path $PSScriptRoot 'Firmware\ATE_430_CP3_FT\MDK-ARM\PCD102_CP3_FT.uvprojx'
$candidateLog=Join-Path $PSScriptRoot 'Build\keil-build.log'
$argsText='-r "{0}" -t "PCD102_CP3_FT" -o "{1}"' -f $candidateProject,$candidateLog
$candidateProcess=Start-Process -FilePath $UV4 -ArgumentList $argsText -WindowStyle Hidden -PassThru
if(-not $candidateProcess.WaitForExit(45000)){throw 'Build still running; inspect it before retrying.'}
$candidateText=Get-Content -LiteralPath $candidateLog -Raw
Write-Output $candidateText
if($candidateProcess.ExitCode -ne 0 -or $candidateText -notmatch '0 Error\(s\), 0 Warning\(s\)'){
    throw "Build failed: $candidateLog"
}

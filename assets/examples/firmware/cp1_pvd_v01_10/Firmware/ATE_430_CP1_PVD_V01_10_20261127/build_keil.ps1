param(
    [string]$UV4 = 'D:\Keil5\UV4\UV4.exe',
    [ValidateSet('PCD102_ATE_430', 'PCD102_ATE_430_FT_PE5', 'PCD102_ATE_430_FT_PE7', 'PCD102_ATE_430_CP_PD89', 'PCD102_ATE_430_CP_PD10_PC1')]
    [string]$Target = 'PCD102_ATE_430_CP_PD10_PC1'
)

$ErrorActionPreference = 'Stop'
$project = Join-Path $PSScriptRoot 'MDK-ARM\PCD102_ATE_430.uvprojx'
$log = Join-Path $PSScriptRoot ('Output\keil-build-{0}.log' -f $Target)

New-Item -ItemType Directory -Path (Split-Path -Parent $log) -Force | Out-Null

# 本命令只做全量编译，不会连接调试器或下载到芯片。
$arguments = '-r "{0}" -t "{1}" -o "{2}"' -f $project, $Target, $log
$process = Start-Process -FilePath $UV4 -ArgumentList $arguments -WindowStyle Hidden -PassThru

if (-not $process.WaitForExit(45000)) {
    throw 'Keil build did not finish within 45 seconds. Check the running build before retrying.'
}

$exitCode = $process.ExitCode

if (-not (Test-Path -LiteralPath $log)) {
    throw "Keil produced no build log (exit $exitCode)."
}

$buildText = Get-Content -LiteralPath $log -Raw
Write-Output $buildText

if ($exitCode -ne 0 -or $buildText -notmatch '0 Error\(s\), 0 Warning\(s\)') {
    throw "Build requires zero errors and zero warnings; see $log"
}

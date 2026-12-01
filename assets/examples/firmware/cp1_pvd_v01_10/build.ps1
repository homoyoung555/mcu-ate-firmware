param([string]$UV4 = 'D:\Keil5\UV4\UV4.exe')
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Firmware\ATE_430_CP1_PVD_V01_10_20261127\build_keil.ps1') -UV4 $UV4 -Target 'PCD102_ATE_430_CP_PD10_PC1'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Firmware\ATE_430_CP1_PVD_V01_10_20261127\Output\CP1_PVD_SWEEP_V01_10.hex') -Destination (Join-Path $PSScriptRoot 'CP1_PVD_SWEEP_V01_10.hex')

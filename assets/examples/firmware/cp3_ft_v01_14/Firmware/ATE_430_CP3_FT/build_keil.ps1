param([string]$UV4 = 'D:\Keil5\UV4\UV4.exe')
$ErrorActionPreference='Stop'
$candidateRoot=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
& (Join-Path $candidateRoot 'build.ps1') -UV4 $UV4

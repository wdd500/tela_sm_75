# Property checker for the sm_75 assembly integrity contract (any version).
# Calls the real functions in sm75-verify-lib.ps1 on fixture trees and real binaries.
param(
  [string]$Version = '0.6.1',
  [ValidateSet('cu128','cu134')][string]$Variant = 'cu134',
  [string]$Root = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\scripts\sm75-verify-lib.ps1')

$root = if ($Root) { $Root } else { (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$swaps = @('bin\tela.exe','bin\tela.dll','lib\tela.lib')
$cuobj = 'C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4\bin\cuobjdump.exe'
$tmp = Join-Path $env:TEMP 'tela-sm75-verify-fixtures'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
$off = Join-Path $tmp 'official'
$out = Join-Path $tmp 'out'
foreach ($d in @($off, $out)) {
  New-Item -ItemType Directory -Force -Path (Join-Path $d 'bin'), (Join-Path $d 'lib'), (Join-Path $d 'assets') | Out-Null
  Set-Content (Join-Path $d 'bin\tela.exe') 'engine'
  Set-Content (Join-Path $d 'bin\tela.dll') 'engine'
  Set-Content (Join-Path $d 'lib\tela.lib') 'importlib'
  Set-Content (Join-Path $d 'assets\data.bin') 'asset'
  Set-Content (Join-Path $d 'LICENSE') 'license'
}

function Assert($name, [bool]$ok, [string]$detail) {
  if (-not $ok) { throw "FAIL $name : $detail" }
  "PASS $name : $detail"
}

# State / invariants: identical trees with complete swap targets satisfy parity and hash checks.
Set-Content (Join-Path $out 'bin\tela.dll') 'sm75-engine'
$p = @(Test-PackageParity $off $out $swaps)
$h = @(Test-UntouchedHashes $off $out $swaps)
Assert 'parity-good' ($p.Count -eq 0) 'identical 6-file layout'
Assert 'hashes-good' ($h.Count -eq 0) 'only the swapped binary differs'

# Transitions / preconditions: missing file, extra file, missing swap target are refused.
Remove-Item (Join-Path $out 'LICENSE')
$p = @(Test-PackageParity $off $out $swaps)
Assert 'parity-missing-refused' ($p.Count -gt 0) ($p -join '; ')
Set-Content (Join-Path $out 'LICENSE') 'license'
Set-Content (Join-Path $out 'extra.txt') 'extra'
$p = @(Test-PackageParity $off $out $swaps)
Assert 'parity-extra-refused' ($p.Count -gt 0) ($p -join '; ')
Remove-Item (Join-Path $out 'extra.txt')
Remove-Item (Join-Path $out 'bin\tela.exe')
$p = @(Test-PackageParity $off $out $swaps)
Assert 'parity-swap-target-refused' ($p.Count -gt 0) ($p -join '; ')
Set-Content (Join-Path $out 'bin\tela.exe') 'engine'

# Postconditions: any change to an untouched file is detected.
Set-Content (Join-Path $out 'assets\data.bin') 'corrupted'
$h = @(Test-UntouchedHashes $off $out $swaps)
Assert 'hash-untouched-change-refused' ($h.Count -gt 0) ($h -join '; ')
Set-Content (Join-Path $out 'assets\data.bin') 'asset'

# Liveness (sampled on real artifacts): official binary fails sm_75-only; built binary passes.
$short = $Version -replace '\.', ''
$officialDll = Join-Path $root "_stage\$Variant-$Version\bin\tela.dll"
$info = Get-BinaryArchSummary $cuobj $officialDll
Assert 'arch-official-refused' (-not $info.OnlySm75) "elf=[$($info.Elf)] ptx=[$($info.Ptx)]"

$builtDll = Join-Path $root "_stage\install-$short-$Variant\bin\tela.dll"
if (-not (Test-Path $builtDll)) { throw 'FAIL arch-built : built sm_75 binary not present yet' }
$info = Get-BinaryArchSummary $cuobj $builtDll
Assert 'arch-built-passes' $info.OnlySm75 "elf=[$($info.Elf)] ptx=[$($info.Ptx)]"

"ALL PROPERTY CHECKS PASSED"

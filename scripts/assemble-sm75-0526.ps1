# Assemble + verify a tela v0.5.26 sm_75 package on top of an official zip tree.
param(
  [Parameter(Mandatory = $true)][ValidateSet('cu128','cu134')][string]$Variant,
  [string]$Official = '',
  [string]$Built = '',
  [string]$Out = '',
  [string]$Zip = '',
  [string]$Root = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'sm75-verify-lib.ps1')
$root = if ($Root) { $Root } else { (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$version = '0.5.26'
if (-not $Official) { $Official = Join-Path $root "_stage\$Variant-$version" }
if (-not $Built) { $Built = Join-Path $root "_stage\install-0526-$Variant" }
if (-not $Out) { $Out = Join-Path $root "tela$version-sm75-$Variant" }
if (-not $Zip) { $Zip = Join-Path $root "tela-windows-x86_64-$Variant-$version-sm75.zip" }
$sevenZip = 'C:\Program Files\7-Zip\7z.exe'
$cuobj = 'C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4\bin\cuobjdump.exe'
$swaps = @('bin\tela.exe','bin\tela.dll','lib\tela.lib')

if (Test-Path $Out) { Remove-Item $Out -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Out | Out-Null
Copy-Item -Path (Join-Path $Official '*') -Destination $Out -Recurse -Force
foreach ($rel in $swaps) {
  $srcItem = Join-Path $Built $rel
  if (-not (Test-Path $srcItem)) { throw "MISSING in build output: $rel" }
  $dst = Join-Path $Out $rel
  New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
  Copy-Item $srcItem $dst -Force
  "swapped $rel"
}

$parity = @(Test-PackageParity $Official $Out $swaps)
if ($parity) { throw ($parity -join '; ') }
"file parity OK: $((Get-RelativeFileList $Out).Count) files"

$bad = @(Test-UntouchedHashes $Official $Out $swaps)
if ($bad) { throw "untouched SHA256 mismatch: $($bad -join ', ')" }
"untouched SHA256 OK"

foreach ($rel in @('bin\tela.dll','bin\tela.exe')) {
  $info = Get-BinaryArchSummary $cuobj (Join-Path $Out $rel)
  "$rel elf=[$($info.Elf)] ptx=[$($info.Ptx)]"
  if (-not $info.OnlySm75) { throw "ARCH CHECK FAILED for $rel" }
}

if (Test-Path $Zip) { Remove-Item $Zip -Force }
& $sevenZip a -tzip -mx=9 "$Zip" "$Out\*" | Select-Object -Last 4
if ($LASTEXITCODE -ne 0) { throw "ZIP FAILED ($LASTEXITCODE)" }
"ZIP: $Zip  bytes=$((Get-Item $Zip).Length)  sha256=$((Get-FileHash $Zip -Algorithm SHA256).Hash)"
"ALL OK -> $Out"

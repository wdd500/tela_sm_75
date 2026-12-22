# Pure checks shared by assemble-sm75-0526.ps1 and the property checker.
function Get-RelativeFileList([string]$Root) {
  if (-not (Test-Path $Root)) { throw "missing root: $Root" }
  return @(Get-ChildItem $Root -Recurse -File |
    ForEach-Object { $_.FullName.Substring($Root.Length + 1) } | Sort-Object)
}

function Test-PackageParity([string]$Official, [string]$Out, [string[]]$Swaps) {
  $off = Get-RelativeFileList $Official
  $got = Get-RelativeFileList $Out
  $diff = @(Compare-Object $off $got)
  if ($diff.Count -gt 0) {
    return @("file list mismatch: " + (($diff | ForEach-Object { "$($_.SideIndicator)$($_.InputObject)" }) -join ', '))
  }
  foreach ($rel in $Swaps) {
    if ($off -notcontains $rel) { return @("swap target missing from official layout: $rel") }
    if (-not (Test-Path (Join-Path $Out $rel))) { return @("swap target missing from output: $rel") }
  }
  return @()
}

function Test-UntouchedHashes([string]$Official, [string]$Out, [string[]]$Swaps) {
  $bad = @()
  foreach ($rel in (Get-RelativeFileList $Official)) {
    if ($Swaps -contains $rel) { continue }
    $a = (Get-FileHash (Join-Path $Official $rel) -Algorithm SHA256).Hash
    $bPath = Join-Path $Out $rel
    if (-not (Test-Path $bPath)) { $bad += "missing:$rel"; continue }
    $b = (Get-FileHash $bPath -Algorithm SHA256).Hash
    if ($a -ne $b) { $bad += "changed:$rel" }
  }
  return $bad
}

function Get-BinaryArchSummary([string]$Cuobj, [string]$Path) {
  if (-not (Test-Path $Path)) { throw "missing binary: $Path" }
  $elf = @(& $Cuobj -lelf $Path | Select-String -Pattern 'sm_\d+' |
    ForEach-Object { [regex]::Match($_.Line, 'sm_\d+').Value } | Group-Object |
    ForEach-Object { "$($_.Name)=$($_.Count)" })
  $ptx = @(& $Cuobj -lptx $Path | Select-String -Pattern 'sm_\d+' |
    ForEach-Object { [regex]::Match($_.Line, 'sm_\d+').Value } | Group-Object |
    ForEach-Object { "$($_.Name)=$($_.Count)" })
  $elfArchs = ($elf | ForEach-Object { ($_ -split '=')[0] }) -join ','
  $ptxArchs = ($ptx | ForEach-Object { ($_ -split '=')[0] }) -join ','
  $onlySm75 = ($elfArchs -eq 'sm_75' -and ($ptxArchs -eq 'sm_75' -or $ptxArchs -eq ''))
  return [pscustomobject]@{
    Elf = ($elf -join ',')
    Ptx = ($ptx -join ',')
    ElfArchs = $elfArchs
    PtxArchs = $ptxArchs
    OnlySm75 = $onlySm75
  }
}

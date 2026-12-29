# Build tela (any upstream tag checked out in -Src) for sm_75 with a chosen CUDA
# toolkit, mirroring the official package layout. Used for 0.5.20-0.6.1 rebuilds.
param(
  [Parameter(Mandatory = $true)][string]$Src,
  [Parameter(Mandatory = $true)][string]$Build,
  [Parameter(Mandatory = $true)][string]$Prefix,
  [string]$CudaHome = 'C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4',
  [string]$VsRoot = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools',
  [int]$Jobs = 16,
  [switch]$Tests
)
$ErrorActionPreference = 'Continue'
$vcvars = Join-Path $VsRoot 'VC\Auxiliary\Build\vcvars64.bat'
$cmake = Join-Path $VsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
$ninjaDir = Join-Path $VsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja'

cmd /c "call `"$vcvars`" >nul 2>&1 && set" | ForEach-Object {
  if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($matches[1])" -Value $matches[2] }
}
$env:CUDA_PATH = $CudaHome
$env:CUDA_HOME = $CudaHome
$env:CUDACXX = Join-Path $CudaHome 'bin\nvcc.exe'
$env:PATH = "$ninjaDir;$(Join-Path $CudaHome 'bin');$env:PATH"

"=== nvcc ==="; & (Join-Path $CudaHome 'bin\nvcc.exe') --version
"=== cl ==="; & cl.exe /Bv

& $cmake -S (Join-Path $Src 'native') -B $Build -G Ninja `
  -DCMAKE_BUILD_TYPE=Release `
  -DCMAKE_CUDA_ARCHITECTURES=75 `
  "-DTELA_TESTS=$(if ($Tests) { 'ON' } else { 'OFF' })" `
  -DCMAKE_CUDA_COMPILER="$($CudaHome -replace '\\','/')/bin/nvcc.exe" `
  -DCMAKE_INSTALL_PREFIX="$($Prefix -replace '\\','/')"
if ($LASTEXITCODE -ne 0) { "CONFIGURE FAILED ($LASTEXITCODE)"; exit 1 }

& $cmake --build $Build --parallel $Jobs
if ($LASTEXITCODE -ne 0) { "BUILD FAILED ($LASTEXITCODE)"; exit 2 }

& $cmake --install $Build
if ($LASTEXITCODE -ne 0) { "INSTALL FAILED ($LASTEXITCODE)"; exit 3 }
"ALL OK -> $Prefix"

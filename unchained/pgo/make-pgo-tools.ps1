# The two things zig 0.16 does not ship for a profile-guided build (FA-Remaster docs/engine-pgo.md "Making a profile"):
#  1. LLVM's profile runtime for x86_64-windows-gnu, built from compiler-rt 21.1.0's lib/profile sources by zig cc, archived by zig ar;
#  2. llvm-profdata.exe 21.1.0, taken out of the official LLVM-21.1.0-win64.exe with 7-Zip (nothing installed).
# Inputs: D:\my_games\tools\llvm-21.1.0\download\ (sha256 checked against the release page, 2026-12-04).
$ErrorActionPreference = 'Stop'
. D:\my_games\tools\env.ps1
$root = 'D:\my_games\tools\llvm-21.1.0'
$dl = Join-Path $root 'download'
$sz = 'C:\Program Files\7-Zip\7z.exe'
$want = @{ 'compiler-rt-21.1.0.src.tar.xz' = 'B065A2686674D931F2696517965260B1C92FFD18A492EFB847FAFB54457D690F';
           'LLVM-21.1.0-win64.exe' = 'E751BE8019B7500B100456C915B4B3C339D8D88B81B3AAD49796D39F700E7EF3' }
foreach ($k in $want.Keys) {
  $h = (Get-FileHash -Path (Join-Path $dl $k) -Algorithm SHA256).Hash
  if ($h -ne $want[$k]) { throw "$k sha256 $h is not the release's $($want[$k])" }
}

# 2. llvm-profdata.exe
$bin = Join-Path $root 'bin'
New-Item -ItemType Directory -Force $bin | Out-Null
& $sz e (Join-Path $dl 'LLVM-21.1.0-win64.exe') 'bin/llvm-profdata.exe' "-o$bin" -y -mmt1 | Out-Null
if (-not (Test-Path (Join-Path $bin 'llvm-profdata.exe'))) { throw 'llvm-profdata.exe not extracted' }
& (Join-Path $bin 'llvm-profdata.exe') --version | Select-Object -First 3

# 1. the profile runtime
$src = Join-Path $root 'src'
if (-not (Test-Path (Join-Path $src 'compiler-rt-21.1.0.src'))) {
  New-Item -ItemType Directory -Force $src | Out-Null
  $tar = Join-Path $src 'compiler-rt-21.1.0.src.tar'
  & $sz e (Join-Path $dl 'compiler-rt-21.1.0.src.tar.xz') "-o$src" -y -mmt1 | Out-Null
  & $sz x $tar "-o$src" -y -mmt1 | Out-Null
  Remove-Item $tar
}
$crt = Join-Path $src 'compiler-rt-21.1.0.src'
$prof = Join-Path $crt 'lib\profile'
$obj = Join-Path $root 'obj'
New-Item -ItemType Directory -Force $obj | Out-Null
$files = @(Get-ChildItem $prof -Filter *.c) + @(Get-Item (Join-Path $prof 'InstrProfilingRuntime.cpp'))
$objs = @()
foreach ($f in $files) {
  $o = Join-Path $obj ($f.BaseName + '.o')
  $cc = if ($f.Extension -eq '.cpp') { 'c++' } else { 'cc' }
  Invoke-FarPy -m ziglang $cc -target x86_64-windows-gnu -O2 -DCOMPILER_RT_HAS_ATOMICS=1 -I (Join-Path $crt 'include') -I $prof -w -c $f.FullName -o $o
  if ($LASTEXITCODE -ne 0) { throw "compile failed: $($f.Name)" }
  $objs += $o
}
$lib = Join-Path $root 'libclang_rt_profile_mingw.a'
if (Test-Path $lib) { Remove-Item $lib }
Invoke-FarPy -m ziglang ar rcs $lib @objs
if ($LASTEXITCODE -ne 0) { throw 'zig ar failed' }
"runtime: $lib ($([math]::Round((Get-Item $lib).Length/1KB)) KB, $($objs.Count) objects)"

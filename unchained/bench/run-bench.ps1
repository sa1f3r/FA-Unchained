# One headless benchmark run of moho64 (FA-Remaster's simulation without graphics), logged to logs\bench\.
#   . D:\my_games\tools\env.ps1
#   & D:\my_games\fa-remaster-notes\bench\run-bench.ps1 -Exe <moho64.exe> -Session b1_setons_4xm28_parallel.lua -Ticks 12000 -Threads 12 -Label base
# The session (and -Orders) names are files in this folder. -Profile turns the engine's own instrument on
# (MOHO64_PROFILE=1: tick distribution, phases, Lua share, peak memory; it reads the clock only).
param(
  [Parameter(Mandatory)] [string]$Exe,
  [Parameter(Mandatory)] [string]$Session,
  [string]$Orders,
  [int]$Ticks = 6000,
  [int]$Threads = 1,
  [uint32]$Seed = 12345,
  [string]$Label = 'run',
  [string]$Init = 'C:\ProgramData\FAForever\bin\init_faf.lua',
  [switch]$Profile,
  [string]$ParCheck,        # shuffle[:seed] | reverse (the order check: results must not change)
  [string]$Fingerprint      # file: the per-beat fingerprint (MOHO64_FINGERPRINT), for determinism comparisons
)
$bench = $PSScriptRoot
$logDir = Join-Path (Split-Path $bench -Parent) 'logs\bench'
New-Item -ItemType Directory -Force $logDir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$name = "{0}_{1}_t{2}_{3}" -f $Label, [IO.Path]::GetFileNameWithoutExtension($Session), $Threads, $stamp
$log = Join-Path $logDir "$name.log"

$env:MOHO64_THREADS = "$Threads"
if ($Profile) { $env:MOHO64_PROFILE = '1'; $env:MOHO64_STATS = '1' } else { Remove-Item Env:MOHO64_PROFILE, Env:MOHO64_STATS -ErrorAction SilentlyContinue }
if ($ParCheck) { $env:MOHO64_PAR_CHECK = $ParCheck } else { Remove-Item Env:MOHO64_PAR_CHECK -ErrorAction SilentlyContinue }
if ($Fingerprint) { $env:MOHO64_FINGERPRINT = $Fingerprint } else { Remove-Item Env:MOHO64_FINGERPRINT -ErrorAction SilentlyContinue }

$args = @('--init', $Init, '--session', (Join-Path $bench $Session), '--seed', "$Seed", '--ticks', "$Ticks")
if ($Orders) { $args += @('--orders', (Join-Path $bench $Orders)) }
$t0 = Get-Date
$p = Start-Process -FilePath $Exe -ArgumentList $args -NoNewWindow -PassThru -Wait `
       -RedirectStandardError "$log.err" -RedirectStandardOutput "$log.out"
$wall = ((Get-Date) - $t0).TotalSeconds
Get-Content "$log.out", "$log.err" -ErrorAction SilentlyContinue | Set-Content $log -Encoding utf8
Remove-Item "$log.out", "$log.err" -ErrorAction SilentlyContinue
"exit=$($p.ExitCode) wall=$([math]::Round($wall,1))s log=$log"
Select-String -Path $log -Pattern 'timing:|tick time|p99|game-speed|peak|ticks per|error|Error|stub' | Select-Object -First 40 | ForEach-Object { $_.Line }

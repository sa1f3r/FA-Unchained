# The game itself (moho64ui, with its picture) for two builds, taking turns: the bench game (4 adaptive AIs, Seton's,
# seed 12345) run ahead to beat 6000 (ten minutes of game) as fast as it goes, then played on; the frame rate
# uncapped, so that a frame's time is the work and not the screen's refresh. One warm-up run first fills this test's own
# shader and pipeline cache, so that no run of the comparison compiles anything. From each run's log: the simulation's
# time per beat, the frames' times, and how long the run took.
param(
  [Parameter(Mandatory)][hashtable]$Builds,
  [Parameter(Mandatory)][string[]]$Order,
  [int]$Repeat = 2,
  [int]$FastForward = 6000,
  [int]$Frames = 20000
)
$ErrorActionPreference = 'Stop'
$bench = $PSScriptRoot
$notes = Split-Path $bench -Parent
$cache = Join-Path $notes 'shaders_ab'
$work = Join-Path $bench 'tour'
New-Item -ItemType Directory -Force $cache, $work | Out-Null
# prefs: the 8 GB ones (High, no ray tracing, textures one step down) with the frame rate uncapped
$prefs = Join-Path $work 'ab_uncapped.prefs'
(Get-Content (Join-Path $bench 'prefs_high_8gb.prefs')) -replace '^(\s*)remaster_frame_rate = [^,]*,', '$1remaster_frame_rate = "uncapped",' |
  Set-Content $prefs -Encoding ascii
if (-not (Select-String -Path $prefs -Pattern 'remaster_frame_rate = "uncapped"' -Quiet)) { throw "remaster_frame_rate not in the prefs" }
$session = Join-Path $bench 'bs_setons_4xadaptive_parallel.lua'

function Invoke-Run([string]$name, [string]$exe, [string]$tag, [int]$frames, [int]$ff) {
  $log = Join-Path $notes "logs\ui-ab-$tag.log"
  $argv = @('--init', 'C:\ProgramData\FAForever\bin\init_faf.lua', '--window', '--size', '1920x1080', '--prefs', "`"$prefs`"",
            '--session', "`"$session`"", '--seed', '12345', '--frames', "$frames", '--shader-cache', "`"$cache`"", '--log', "`"$log`"")
  if ($ff -gt 0) { $argv += @('--fast-forward', "$ff") }
  $t0 = Get-Date
  $p = Start-Process -FilePath $exe -ArgumentList $argv -PassThru -Wait
  $wall = ((Get-Date) - $t0).TotalSeconds
  $ft = (Select-String -Path $log -Pattern 'window: frame to frame' | Select-Object -Last 1).Line
  $bt = (Select-String -Path $log -Pattern 'window: \d+ beats:' | Select-Object -Last 1).Line
  $sh = (Select-String -Path $log -Pattern 'shaders this start: \d+ compiled' | Select-Object -Last 1).Line
  $o = [ordered]@{ build = $name; tag = $tag; exit = $p.ExitCode; wall_s = [math]::Round($wall, 1) }
  if ($ft -match 'frame to frame ([\d.]+) ms \(middle\), ([\d.]+) \(95%\), ([\d.]+) \(99%\), ([\d.]+) longest; (\d+) of (\d+) over 20 ms') {
    $o.median_ms = $Matches[1]; $o.p95_ms = $Matches[2]; $o.p99_ms = $Matches[3]; $o.longest_ms = $Matches[4]; $o.over20 = "$($Matches[5])/$($Matches[6])"
  }
  if ($bt -match '(\d+) beats: ([\d.]+) ms each the simulation') { $o.beats = $Matches[1]; $o.sim_ms = $Matches[2] }
  if ($sh -match 'shaders this start: (\d+) compiled') { $o.compiled = $Matches[1] }
  [pscustomobject]$o
}

$rows = @()
$rows += Invoke-Run 'warmup' $Builds[$Order[-1]] 'warmup' 8000 0
for ($k = 1; $k -le $Repeat; $k++) {
  foreach ($name in $Order) { $rows += Invoke-Run $name $Builds[$name] "$name-$k" $Frames $FastForward }
}
$rows | Format-Table -AutoSize | Out-String -Width 250
$rows | Export-Csv (Join-Path $notes 'logs\ui-ab.csv') -NoTypeInformation -Encoding utf8

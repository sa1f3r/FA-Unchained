# The shipped shader folder for this build, made as the renderer's own note describes it (docs/render-answers.md,
# "The folder's content"): short windowed games through the settings that bring shaders of their own (FSR 3, ray
# tracing on and off, lying snow, night, storm, autumn, the lower presets and the original look), each with the shader
# cache pointed at a fill folder and the shaders already shipped given, so that the fill folder gets only what is new.
# The new DXIL is then added to shaders_shipped (the driver's pipelines-d3d12.bin belongs to one card and is left out).
param(
  [string]$Exe = 'D:\my_games\fa-remaster\build-ui-lto-pgo\moho64ui.exe',
  [int]$Frames = 15000,
  [switch]$DryRun  # (only write the prefs and session files, and show what differs from the base ones)
)
$ErrorActionPreference = 'Stop'
$bench = $PSScriptRoot
$notes = Split-Path $bench -Parent
$fill = Join-Path $notes 'shaders_fill3'
$shipped = Join-Path $notes 'shaders_shipped'
$work = Join-Path $bench 'tour'
New-Item -ItemType Directory -Force $fill, $work | Out-Null
$basePrefs = Get-Content (Join-Path $bench 'prefs_high_8gb.prefs')
$baseSession = Get-Content (Join-Path $bench 'bs_setons_4xadaptive_parallel.lua')

# The presets' values as options.lua has them (remasterPresets[0] and [1]).
$opt = Get-Content 'D:\my_games\fa-remaster\ui\data\hook\lua\options\options.lua' -Raw
function Get-Preset([int]$level) {
  $m = [regex]::Match($opt, "\[$level\] = \{(.*?)\},\s*(\[|\})", 'Singleline')
  $h = [ordered]@{}
  foreach ($kv in [regex]::Matches($m.Groups[1].Value, "(\w+) = ('[^']*'|[\d.]+)")) { $h[$kv.Groups[1].Value] = $kv.Groups[2].Value -replace "'", '"' }
  $h['remaster_preset'] = "$level"
  $h
}

# A prefs file: the options table's own lines replaced, missing keys added at its top.
function New-Prefs([string]$name, $values) {
  $lines = [Collections.Generic.List[string]]::new([string[]]$basePrefs)
  # (the profile's lower-case "options" table, not the file's "Options"; it ends at the "}" of its own indent)
  $hit0 = $lines | Select-String -CaseSensitive -Pattern '^(\s*)options\s*=\s*\{' | Select-Object -First 1
  $at = $hit0.LineNumber
  $indent = $hit0.Matches[0].Groups[1].Value
  foreach ($k in $values.Keys) {
    $v = $values[$k]
    $hit = $false
    for ($i = $at; $i -lt $lines.Count; $i++) {
      if ($lines[$i] -match "^$indent\},?\s*$") { break }
      if ($lines[$i] -match "^(\s*)$k\s*=\s*[^,]*,\s*$") { $lines[$i] = "$($Matches[1])$k = $v,"; $hit = $true; break }
    }
    if (-not $hit) { $lines.Insert($at, "$indent    $k = $v,") }
  }
  $f = Join-Path $work "$name.prefs"
  [IO.File]::WriteAllLines($f, $lines)
  $f
}

# A session file: the bench game with the day and the weather named.
function New-Session([string]$name, [string]$day, [string]$weather) {
  $out = foreach ($l in $baseSession) {
    $l
    if ($l -match '\["RemasterSimOrderVersion"\]') {
      "    [`"RemasterDayStart`"] = `"$day`","
      "    [`"RemasterWeather`"] = `"$weather`","
    }
  }
  $f = Join-Path $work "$name.lua"
  [IO.File]::WriteAllLines($f, [string[]]$out)
  $f
}

$runs = @(
  @{ name = 'fsr3_rt';      prefs = @{ remaster_preset = '4'; remaster_ray_tracing = '1'; remaster_temporal_upscale = '1'; remaster_upscale = '0.67'; texture_level = '0' }; day = 'noon'; weather = 'clear' },
  @{ name = 'fsr3_nort';    prefs = @{ remaster_temporal_upscale = '1'; remaster_upscale = '0.67' }; day = 'morning'; weather = 'cloudy' },
  @{ name = 'snow_night';   prefs = @{}; day = 'night'; weather = 'snow'; ff = 1500 },
  @{ name = 'storm_autumn'; prefs = @{ remaster_season = '1' }; day = 'dusk'; weather = 'storm' },
  @{ name = 'rt_fog_dawn';  prefs = @{ remaster_preset = '4'; remaster_ray_tracing = '1' }; day = 'dawn'; weather = 'fog' },
  @{ name = 'low';          prefs = (Get-Preset 1); day = 'afternoon'; weather = 'rain' },
  @{ name = 'original';     prefs = (Get-Preset 0); day = 'map'; weather = 'none' }
)
foreach ($r in $runs) {
  $before = @(Get-ChildItem $fill -Filter *.dxil -ErrorAction SilentlyContinue).Count
  $prefs = New-Prefs $r.name $r.prefs
  $session = New-Session $r.name $r.day $r.weather
  if ($DryRun) {
    "== $($r.name)"
    Compare-Object $basePrefs (Get-Content $prefs) | ForEach-Object { "  prefs $($_.SideIndicator) $($_.InputObject.Trim())" }
    Compare-Object $baseSession (Get-Content $session) | ForEach-Object { "  session $($_.SideIndicator) $($_.InputObject.Trim())" }
    continue
  }
  $log = Join-Path $notes "logs\tour-$($r.name).log"
  $argv = @('--init', 'C:\ProgramData\FAForever\bin\init_faf.lua', '--window', '--size', '1920x1080', '--prefs', "`"$prefs`"",
            '--session', "`"$session`"", '--seed', '12345', '--frames', "$Frames", '--shader-cache', "`"$fill`"", '--shipped-shaders', "`"$shipped`"", '--log', "`"$log`"")
  if ($r.ff) { $argv += @('--fast-forward', "$($r.ff)") }
  $t0 = Get-Date
  $p = Start-Process -FilePath $Exe -ArgumentList $argv -PassThru -Wait -WindowStyle Normal
  $after = @(Get-ChildItem $fill -Filter *.dxil -ErrorAction SilentlyContinue).Count
  $line = (Select-String -Path $log -Pattern 'shaders this start' | Select-Object -Last 1).Line
  '{0,-13} exit={1} {2,5:N0}s new dxil={3}  {4}' -f $r.name, $p.ExitCode, ((Get-Date) - $t0).TotalSeconds, ($after - $before), ($line -replace '^.*shaders this start: ', '')
}
$new = 0
foreach ($f in Get-ChildItem $fill -Filter *.dxil -File) {
  $t = Join-Path $shipped $f.Name
  if (-not (Test-Path $t)) { Copy-Item $f.FullName $t; $new++ }
}
Get-ChildItem $shipped -File | Measure-Object Length -Sum | ForEach-Object { "added $new; shaders_shipped: $($_.Count) files, $([math]::Round($_.Sum/1MB,1)) MB" }

# Builds against each other on the same runs, taking turns (A B C, A B C, ...) so that a drift of the PC's speed over
# the minutes (heat, the clock) falls on every build alike. One CSV row a run (run-matrix.ps1, set 'ab'), the label
# being the build's name with the given suffix; then the mean of each build's rows, per run.
#   & ab-compare.ps1 -Builds @{ plain = '...\build-zig\moho64.exe'; lto = '...'; pgo2 = '...' } -Order plain,lto,pgo2 -Repeat 2 -Suffix ab1
param(
  [Parameter(Mandatory)][hashtable]$Builds,
  [Parameter(Mandatory)][string[]]$Order,
  [int]$Repeat = 2,
  [string]$Suffix = 'ab'
)
$bench = $PSScriptRoot
for ($k = 1; $k -le $Repeat; $k++) {
  foreach ($name in $Order) {
    & (Join-Path $bench 'run-matrix.ps1') -Exe $Builds[$name] -Label "$name-$Suffix" -Set ab -Repeat 1
  }
}
$csv = Import-Csv (Join-Path (Split-Path $bench -Parent) 'logs\bench\results.csv')
$rows = $csv | Where-Object { $_.label -like "*-$Suffix" }
$keys = $rows | ForEach-Object { "$($_.scenario) t$($_.threads)" } | Select-Object -Unique
''
'{0,-22} {1}' -f 'run', (($Order | ForEach-Object { '{0,22}' -f "$_ mean / p99 ms" }) -join '')
foreach ($key in $keys) {
  $cells = foreach ($name in $Order) {
    $r = @($rows | Where-Object { $_.label -eq "$name-$Suffix" -and "$($_.scenario) t$($_.threads)" -eq $key })
    $m = ($r | ForEach-Object { [double]$_.mean_ms } | Measure-Object -Average).Average
    $p = ($r | ForEach-Object { [double]$_.p99_ms } | Measure-Object -Average).Average
    '{0,22}' -f ('{0:N3} / {1:N1}' -f $m, $p)
  }
  '{0,-22} {1}' -f $key, ($cells -join '')
}

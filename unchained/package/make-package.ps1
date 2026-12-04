# FA-Unchained: the folder for other PCs and its zip.
# The engine's own packager (ui/tools/package.py program) stages the folder; then the program gets its FA-Unchained
# name, our install guides go in (Russian and English), install.cfg gets its explaining lines, manifest.json is written
# again so that it lists all of it, the stage is checked against it (package.py verify), and one zip of it is made.
#
#   & unchained\package\make-package.ps1 -Exe build-ui-unchained\moho64ui.exe
#
# Paths below are the build machine's (D:\my_games\...): env.ps1 there sets up the portable Python ($FAR_PY,
# Invoke-FarPy) and the repository path ($FAR_REPO). Change them for your own machine.
param(
  [Parameter(Mandatory)][string]$Exe,
  [string]$Shaders = 'D:\my_games\fa-remaster-notes\shaders_shipped',
  [string]$Out = 'D:\my_games\FA-Unchained',
  [string]$Zip = 'D:\my_games\FA-Unchained-v1.0.0-win64.zip',
  [string]$Faf = 'C:/ProgramData/FAForever',
  [string]$ExeName = 'FA Unchained.exe',
  [string[]]$Docs = @((Join-Path $PSScriptRoot 'INSTALL.txt'), (Join-Path $PSScriptRoot 'УСТАНОВКА.txt'))
)
$ErrorActionPreference = 'Stop'
$Exe = (Resolve-Path $Exe).Path
. D:\my_games\tools\env.ps1
Set-Location $FAR_REPO
if ((Test-Path $Out) -and (Get-ChildItem $Out -Force | Select-Object -First 1)) { throw "$Out is not empty" }
if (Test-Path $Zip) { throw "$Zip exists" }
Invoke-FarPy ui\tools\package.py program --exe $Exe --shaders $Shaders --faf $Faf --out $Out
if ($LASTEXITCODE -ne 0) { throw "package.py program failed" }

# The program's FA-Unchained name. The program finds install.cfg, data\ and the shaders beside itself, whatever its
# own file is called; the packager's README.txt names the program, so it gets the new name too.
$utf8 = New-Object System.Text.UTF8Encoding($false)
if ($ExeName -ne 'FA Remastered.exe') {
  Rename-Item (Join-Path $Out 'FA Remastered.exe') $ExeName
  $readme = Join-Path $Out 'README.txt'
  $t = [IO.File]::ReadAllText($readme, [Text.Encoding]::UTF8)
  $pad = $ExeName.PadRight('FA Remastered.exe'.Length)
  $t = $t.Replace('  FA Remastered.exe   the program', "  $pad   the program (FA-Unchained build)").Replace('(FA Remastered.exe and data\)', "($ExeName and data\)")
  [IO.File]::WriteAllText($readme, $t, $utf8)
}

# The install guides: UTF-8 with a byte-order mark (every Notepad reads it so), Windows line ends.
$utf8bom = New-Object System.Text.UTF8Encoding($true)
foreach ($d in $Docs) {
  $text = [IO.File]::ReadAllText($d, [Text.Encoding]::UTF8) -replace "`r?`n", "`r`n"
  [IO.File]::WriteAllText((Join-Path $Out (Split-Path $d -Leaf)), $text, $utf8bom)
}

# install.cfg: comment lines first (no "=" in them), then the one setting. The program skips lines that begin with "#"
# or have no "="; a byte-order mark that Notepad may add when the player saves then sits on a comment line, never on
# the faf line (main.cpp reads the name before "=" as it is).
$cfg = @(
  '# FA-Unchained: where FAF''s data folder is on this PC (the folder with bin\init_faf.lua and fa_path.lua).',
  '# Not the FAF client''s program folder. Forward slashes. If it is elsewhere, change the path below, for example:  faf  E:/FAForever',
  "faf = $Faf"
) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Out 'install.cfg'), $cfg + "`r`n", $utf8)

# manifest.json again, with the same commit, times and program stamp, now listing the guides and the new name as well.
$py = @'
import json, os, sys
sys.path.insert(0, os.path.join(sys.argv[2], "ui", "tools"))
import package
stage = sys.argv[1]
with open(os.path.join(stage, "manifest.json"), encoding="utf-8") as f:
    m = json.load(f)
n, total = package.write_manifest(stage, m["commit"], m["commit_date"], m["made"],
                                  {"program_stamp": m.get("program_stamp"), "pe_subsystem": m.get("pe_subsystem")})
print(f"manifest.json: {n} files, {total / 1e6:.1f} MB")
'@
$pyFile = Join-Path $env:TEMP 'remanifest.py'
[IO.File]::WriteAllText($pyFile, $py, $utf8)
Invoke-FarPy $pyFile $Out $FAR_REPO
if ($LASTEXITCODE -ne 0) { throw "manifest rewrite failed" }
Remove-Item $pyFile
Invoke-FarPy ui\tools\package.py verify --folder $Out
if ($LASTEXITCODE -ne 0) { throw "package.py verify failed" }

# One zip of the folder (Python's zipfile: names with Russian letters are stored as UTF-8 and flagged so, which
# Windows Explorer reads). The folder itself is the zip's top folder.
$pz = @'
import os, sys, zipfile
src, dst = sys.argv[1], sys.argv[2]
top = os.path.basename(os.path.normpath(src))
with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for base, dirs, files in os.walk(src):
        dirs.sort()
        for name in sorted(files):
            p = os.path.join(base, name)
            z.write(p, os.path.join(top, os.path.relpath(p, src)).replace(os.sep, "/"))
print(f"{dst}: {os.path.getsize(dst) / 1e6:.1f} MB")
'@
$pzFile = Join-Path $env:TEMP 'zipstage.py'
[IO.File]::WriteAllText($pzFile, $pz, $utf8)
Invoke-FarPy $pzFile $Out $Zip
if ($LASTEXITCODE -ne 0) { throw "zip failed" }
Remove-Item $pzFile

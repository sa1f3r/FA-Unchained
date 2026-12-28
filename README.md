<h1 align="center">FA-Unchained</h1>

<p align="center">
  <b>Supreme Commander: Forged Alliance, unchained from its 2007 engine.</b><br>
  64-bit · the simulation on every CPU core · Direct3D 12 renderer · a ready-to-play build, tuned by the compiler on real games.<br>
  Bring your own game.
</p>

<p align="center">
  <a href="https://github.com/sa1f3r/FA-Unchained/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/sa1f3r/FA-Unchained?label=download&color=257de0"></a>
  <img alt="Windows x64" src="https://img.shields.io/badge/Windows-10%20%7C%2011%20x64-257de0">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/licence-MIT-666666"></a>
</p>

<p align="center"><b>English</b> · <a href="README.ru.md">Русский</a></p>

<p align="center">
  <img src="unchained/assets/skirmish-4ai-minute14.jpg" alt="FA-Unchained: minute 14 of a skirmish against four AIs on Seton's Clutch" width="900">
  <br><sub>Minute 14 of a skirmish against four FAF AIs on Seton's Clutch, rendered by the FA-Unchained build.</sub>
</p>

> Built on the open-source **[FA-Remaster](https://github.com/invictus-1/FA-Remaster)** engine by invictus-1 (MIT).
> FA-Unchained is our build of it: optimised, packaged, measured and ready to play.

---

## The old engine's pain

You know the moment. Forty minutes in, the map is full, experimentals are walking, and the game clock starts to
crawl. Your CPU has six, eight, sixteen cores, and the game leans on one of them. Task Manager shows the PC half
asleep while Forged Alliance chokes.

That is the 2007 engine:

- **One core.** The simulation (every unit, every shot, every AI decision) runs on a single thread. When that
  thread can't keep up, the whole game slows down.
- **32-bit.** It can never use more than 4 GB of memory, however much your PC has.
- **A 2007 renderer** on today's graphics cards.

FA-Unchained runs **your own** Forged Alliance (the same FAF scripts, units, AIs, maps and mods) on a modern engine
without those limits, in a build tuned for speed.

## At a glance

|  |  |
|---|---|
| 🧠 **Every core** | big battles are simulated on all your CPU threads |
| 🧮 **64-bit** | no 4 GB ceiling. The heaviest test game (16,000 units) took 1.2 GB |
| ⚡ **10–15 % faster simulation** | than the same engine built the standard way, thanks to LTO + PGO trained on 11 real games |
| 📉 **9–15 % less stutter** | the slowest 1 % of simulation ticks (p99) is shorter by as much |
| 🎯 **Bit-identical games** | the optimised build plays the very same game, checked tick by tick with world-state fingerprints |
| 🚀 **Plays at once** | 719 precompiled shaders included: no minutes of shader compiling on the first start |
| 🗺️ **Your FAF game** | FAF 3841's scripts, maps from FAF and Steam, FAF's AIs and M28, mods from your FAF vault |
| 🧹 **Nothing installed** | unzip and play. Your Steam game and FAF are only read, never changed |

## Download

**[⬇ FA-Unchained v1.0.2 for Windows x64 (41 MB)](https://github.com/sa1f3r/FA-Unchained/releases/latest)**

You need Forged Alliance (Steam or another licence) and the FAF client, started once. Quick start [below](#install);
the full guide is in the zip ([INSTALL.txt](unchained/package/INSTALL.txt), [УСТАНОВКА.txt](unchained/package/УСТАНОВКА.txt)).

---

## Results

All numbers come from one test PC: **Ryzen 5 5600 (6 cores, 12 threads), 16 GB RAM, RTX 3070 8 GB, Windows 11,
1080p 165 Hz**, FAF 3841. Every log behind them is in [`unchained/results/`](unchained/results).

### Simulation speed

The same games, with the same seed, played by two builds of the same source:

- **FA-Remaster, standard build:** the engine built with the command in its README (`py tools/build_zig.py`), without
  link-time optimisation or a profile;
- **FA-Unchained:** the same code built with LTO and PGO, with a profile from 11 training games.

The simulation was timed headless (the engine's `moho64`, built both ways); the game runs the same simulation code,
built with the same flags and profile. The builds ran in turns (A B A B…) on an otherwise idle PC, so slow drift of
the machine falls on both alike.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="unchained/assets/bench-mean-dark.svg">
  <img alt="Average simulation time per tick: FA-Unchained is 15% faster in a 4-AI skirmish, 14% in a 16,000-unit battle, 10% against 4 M28 AIs" src="unchained/assets/bench-mean-light.svg" width="760">
</picture>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="unchained/assets/bench-p99-dark.svg">
  <img alt="Slowest 1% of simulation ticks (p99): 9 to 15% shorter with FA-Unchained" src="unchained/assets/bench-p99-light.svg" width="760">
</picture>

| Game | Threads | Standard build: average / p99 | **FA-Unchained: average / p99** | Change |
|---|---|---|---|---|
| Skirmish, 4 standard AIs (Seton's Clutch, 15 min) | 12 | 3.99 ms / 15.3 ms | **3.38 ms / 12.9 ms** | −15 % / −15 % |
| Battle, 16,000 units | 12 | 28.5 ms / 35.9 ms | **24.5 ms / 31.3 ms** | −14 % / −13 % |
| Skirmish, 4 × M28 AI (Seton's Clutch, 15 min) | 6 | 5.57 ms / 17.8 ms | **5.00 ms / 15.4 ms** | −10 % / −13 % |
| Skirmish, 4 × M28 AI (Seton's Clutch, 15 min) | 12 | 5.61 ms / 17.0 ms | **5.06 ms / 15.5 ms** | −10 % / −9 % |

<sub>Time per simulation tick, lower is better. p99 is the slowest 1 % of ticks, the ones you feel as stutter.
2 runs per build and game; 5 for the battle with FA-Unchained.</sub>

The game runs at 10 ticks per second, so a tick has 100 ms before the game falls behind. Here is how much room is
left in the biggest battle we tried:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="unchained/assets/headroom-dark.svg">
  <img alt="16,000-unit battle: 16.0 ticks per second in the original single-thread order, 35.0 multicore with the standard build, 40.8 with FA-Unchained; the game needs 10" src="unchained/assets/headroom-light.svg" width="760">
</picture>

| 16,000-unit battle | Ticks per second | Time per tick |
|---|---|---|
| Original single-thread order, standard build, 1 thread | 16.0 | 62.4 ms |
| Multicore, standard build, 12 threads | 35.0 | 28.5 ms |
| **Multicore, FA-Unchained, 12 threads** | **40.8** | **24.5 ms** |

<sub>The first row is from a separate quiet run of the standard build (12:49 in the logs), the other two from the
interleaved A/B above. "Original order" is the engine's mode that steps the simulation in the original game's
order on one core. It is not the original 2007 executable, which we did not measure (see the FAQ).</sub>

**Where the cores help, and where they don't yet.** In a 16,000-unit battle the multicore order is 2.1× faster than
the original order. In an ordinary skirmish, and against M28, the game is bound by Lua: the AIs' scripts, on one
core. There the compiler's 10–15 % is the gain, and Lua is the next frontier (see the [roadmap](#roadmap)).

### In the game, with graphics

A skirmish against four FAF AIs on Seton's Clutch, in a 1080p window, on the test PC:

| Settings | Frame time (median / 95 % / 99 %) | Frames over 20 ms | Simulation per tick | Video memory |
|---|---|---|---|---|
| Ultra + ray tracing, 10 min of game | 7.8 / 13.0 / 14.9 ms (~128 fps) | 57 of 71,807 | 4.15 ms | 1.1 GB |
| Recommended for 8 GB (High, no ray tracing) | 6.1 / 6.8 / 7.5 ms (held at the screen's 165 Hz) | 17 of 51,820 | 2.07 ms | 0.9 GB |

<sub>These ran with earlier builds of this configuration (LTO; LTO + the first PGO profile) while other work ran in the
background, so they are a floor, not an A/B. The renderer was not touched: its share of a frame is the engine's.</sub>

**The packaged copy, run as on a new PC** (fresh profile, empty shader cache, FAF found through `install.cfg`): a
4-AI skirmish loads in **17 s**, and the shader compiler runs **0** times: all 183 shaders the game needs come from
the shipped set.

### Same game, bit for bit

An optimising compiler must not change the game: replays and every comparison depend on it. The engine can write a
fingerprint of the whole world state after every tick (`MOHO64_FINGERPRINT`). Both builds ran the same games and the
fingerprint files were compared byte by byte ([`check-determinism.ps1`](unchained/bench/check-determinism.ps1)):

| Game | Ticks | Standard build vs FA-Unchained |
|---|---|---|
| 4 standard AIs, multicore order, 12 threads | 3,000 | ✅ identical |
| 4 standard AIs, original order, 1 thread | 3,000 | ✅ identical |
| Battle of 16,000 units, 12 threads | 600 | ✅ identical |
| 4 × M28, 12 threads | 3,000 | ✅ identical |

The build keeps the engine's floating-point flags (`-ffp-contract=off -fno-fast-math`). PGO changes how the code is
laid out and inlined, never what it computes. The fingerprint files are in
[`unchained/results/fingerprints/`](unchained/results/fingerprints).

### Honest notes

- **Two measurement blocks were thrown out.** One ran the builds one after another instead of in turns, and came out
  about 10 % off when repeated interleaved: something slowed the machine during those minutes. Its rows stay in
  [`results.csv`](unchained/results/results.csv) labelled `after`, unused. A second set was stopped when another game
  started on the PC mid-run; its rows were removed.
- **The release executable is the one that was measured.** It was rebuilt from the published commit, and against the
  benchmarked binary only 56 bytes differ: the commit hash, the build time and the debug-file id.
- **No comparison with the original 2007 `ForgedAlliance.exe`.** Running it the same way needs the FAF client and an
  account, which we did not use for testing.

---

## Install

1. **Forged Alliance:** installed (Steam or another licence).
2. **FAF:** install the client from [faforever.com](https://faforever.com), log in, point it at your game folder, and
   start one game through it (Play → Custom → Create, wait for the lobby, close). This downloads FAF's game files to
   `C:\ProgramData\FAForever`.
3. **FA-Unchained:** [download the zip](https://github.com/sa1f3r/FA-Unchained/releases/latest), unzip it anywhere,
   run **`FA Unchained.exe`**.

> [!IMPORTANT]
> **FAF has two folders.** The client *program* can be anywhere (say `D:\Programs\FAF Client`); the engine doesn't
> need it. FAF's *data* folder (with `bin\init_faf.lua` and `fa_path.lua`) is `C:\ProgramData\FAForever` by default,
> even when the client is on another drive. `install.cfg` beside the exe names the data folder and usually needs no
> change. If yours is elsewhere, write it there: `faf = E:/FAForever` (forward slashes).

> [!NOTE]
> Windows SmartScreen may say "Windows protected your PC": the exe has no paid code-signing certificate.
> Click **More info → Run anyway**. You can check the zip's SHA-256 on the release page, or build it yourself.

**Requirements:** Windows 10/11 x64 · a CPU with SSE4.2 and POPCNT (any Ryzen, Intel Core 2nd generation or newer) ·
a Direct3D 12 card with Shader Model 6.0 (GTX 900 / RX 400 / Intel UHD 600 and newer; ray tracing on RTX 20xx /
RX 6000 and newer) · 8 GB RAM, 16 GB better.

**First start:** the first game on a new PC loads for up to a minute while the graphics driver builds its pipelines
for your card ("Preparing graphics for this PC"); after that it's quick. If your card has 8 GB or less, take
**Use recommended** when the "Recommended settings for this PC" box comes up.

**Where things live:** settings, logs and replays are in `%LOCALAPPDATA%\FA Remastered\` (the engine's name; the
window says FA Remastered too). To uninstall, delete the game folder and that one.

## How to play

- Main menu → **Skirmish**. Keep the lobby option **Simulation Order = Remastered** (the multicore mode; *Original*
  is only for old replays).
- **AIs:** all of FAF's (Adaptive, Rush, Turtle, Tech…). For **M28AI** the engine swaps in its own faster variant,
  which makes the same decisions.
- **Mods:** the Mods button in the lobby lists everything in FAF's mods folder
  (`Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance\mods`). Install through the FAF vault or
  unzip by hand, tick in the lobby.
- **Graphics:** Options → **Remastered** tab: preset, ray tracing, FSR, the video memory bar and *Use recommended*.
  The lobby has the new looks: time of day, weather, map edge. Every new look can be switched back to the original's.

## What works, what doesn't

| ✅ Works | ⚠️ Not yet, or not checked |
|---|---|
| Skirmish vs AI, all four factions, maps from FAF and Steam | **Saving** mid-game: the engine's save function isn't written yet. Replays work |
| Multicore simulation, 64-bit memory | **Online play.** The FAF client launches its own exe; this engine is separate |
| FAF's AIs and M28 | **Campaign**: an operation can't be saved yet, and none has been played to its end in a check |
| Mods from the FAF vault, UI and gameplay, also precompiled ones (v1.0.2)* | Lobby option *Prebuilt units* does nothing |
| Replays of your own games | A few effects (teleport and the like) look different: three emitter functions are missing |
| The campaign's six operations, from FA-Unchained's own menu ([not the FAF client](#faq)) | **LAN and co-op** (v1.1.0, a test build): checked with two programs on one PC, not yet on two PCs or with 3-4 players |
| Local network games, and the campaign in co-op for up to 4 (v1.1.0, [pre-release](https://github.com/sa1f3r/FA-Unchained/releases)) | |
| FAF 3841, the current version (checked) | Precompiled shaders cover Direct3D 12 only; switching to Vulkan compiles them once, for a few minutes |
| | FAF's standard AI sometimes logs an error at `aiutilities.lua(3526)` and one engineer drops a building. The cause is not proven yet |

<sub>* A mod that calls an engine function that isn't written yet may work only in part. The functions FAF's own
scripts call that are still stubs are listed in [`unchained/results/engine-stubs/`](unchained/results/engine-stubs).</sub>

## FAQ

<details>
<summary><b>Can I play online on FAF with it?</b></summary>

No. The FAF client starts its own game executable and talks to FAF's servers; this engine is separate and
cannot join them. For online games use FAF as usual. The two live side by side happily.

From v1.1.0 it has games of its own on a local network: **Multiplayer LAN** in its main menu, with everybody on the
same FA-Unchained version. One against one, together against AIs, or the campaign's operations in co-op.
</details>

<details>
<summary><b>I started the campaign and got plain FAF. Why?</b></summary>

Because the FAF client started it. The client's Coop tab (and Steam) always runs the old 32-bit exe, so you get
the plain game. Start `FA Unchained.exe` and choose **Campaign** in its main menu: the six Forged Alliance
operations play there: each loads on Hard in 4–6 s and plays without a script error (checked over the first
100 s of every operation and 80 minutes of operation 1; none yet to its end). Expect three differences from a
skirmish. Your mods are off: FAF's own scripts start an
operation with GPG's Campaign Branch mod only, as in FAF. There is no time of day or weather, which are lobby
options. And an operation can't be saved yet.
</details>

<details>
<summary><b>Does the download contain game files?</b></summary>

No. Not one file of Forged Alliance or FAF is in it. The engine reads them from your own installation, read-only.
Without your own Forged Alliance and FAF it will not start.
</details>

<details>
<summary><b>Does it change gameplay or balance?</b></summary>

No. It runs FAF's own game scripts. The optimised build plays bit for bit the same game as the standard build (see
[Same game, bit for bit](#same-game-bit-for-bit)), and the engine's author checks the engine itself against replays
of the original game, beat by beat ([details](FA-Remaster-README.md#where-it-stands-november-2026)).
</details>

<details>
<summary><b>Will it mess up my FA or FAF install?</b></summary>

No. It never writes to the Steam game or to FAF's folders. Its own settings, logs and replays go to
`%LOCALAPPDATA%\FA Remastered\`. It reads your Forged Alliance profile once on the first start, without changing it.
</details>

<details>
<summary><b>What exactly does FA-Unchained add to the engine?</b></summary>

The engine (FA-Remaster by invictus-1) is the 64-bit, multicore rewrite. It is open source and builds from its
repository, but has no ready download yet. FA-Unchained is a ready-to-play, faster build of it:

- **PGO for the game itself.** The engine's scripts could build only the headless simulator with a profile;
  FA-Unchained adds `--pgo-use` to the game's build ([`ui/build_ui.py`](ui/build_ui.py)), so the executable you
  play is the optimised one.
- **A profile trained on 11 real games:** 4 standard AIs, 4 × M28, battles of 4,000 and 16,000 units; 1, 6 and 12
  threads; both simulation orders. The training games use other seeds than the measured ones. The profile is in
  [`unchained/pgo/`](unchained/pgo).
- **Measured, not guessed:** an interleaved A/B harness, a determinism check, and every log published.
- **A package for other PCs:** 719 precompiled shaders (a tour over every setting that needs shaders of its own:
  Ultra, ray tracing, FSR 3, snow, night, storm, autumn, Low, the original look), an `install.cfg` that finds FAF,
  and guides in English and Russian.
</details>

<details>
<summary><b>How does it compare with the original ForgedAlliance.exe?</b></summary>

We haven't measured that: running the original the same way needs the FAF client and an account, which we didn't
use for testing. The closest we have is the engine's *original order* mode, which steps the simulation in the
original's order on one core. A 16,000-unit battle runs at 16 ticks/s there, and at 41 ticks/s with FA-Unchained on
12 threads.
</details>

<details>
<summary><b>My 8 GB card stutters on Ultra.</b></summary>

Take **Use recommended** (the first-start box, or Options → Remastered). By the engine author's measurements, a late
game at 1440p on the top settings uses about 7.8 GB of video memory, right at the edge of an 8 GB card.
</details>

<details>
<summary><b>Is it safe? Why does Windows warn me?</b></summary>

The exe isn't signed with a paid certificate, so SmartScreen doesn't know it. Everything in it is built from this
repository: check the zip's SHA-256 on the release page, or build it yourself (below). The zip's `manifest.json`
lists every file with its checksum.
</details>

---

## Build it yourself

Windows, Python 3 and `ziglang` 0.16 (the compiler; no Visual Studio or SDK needed):

```powershell
py -m pip install "ziglang==0.16.*"
# the game, as released: LTO + PGO with the published profile, no console window
py ui/build_ui.py --lto --gui --pgo-use unchained/pgo/moho64-v2.profdata --out build-ui-unchained
# the headless simulator, for benchmarks
py tools/build_zig.py --lto --pgo-use unchained/pgo/moho64-v2.profdata --out build-zig-unchained
```

Then [`unchained/package/make-package.ps1`](unchained/package/make-package.ps1) makes the folder and the zip (the
engine's own packager, plus our name, guides and `install.cfg`). It and the bench scripts use the test machine's
paths (`D:\my_games\...`): adjust them for yours. The profile matches the source as published; after big changes to
the simulation or Lua, train a new one ([`unchained/pgo/`](unchained/pgo), [docs/engine-pgo.md](docs/engine-pgo.md)).

**Benchmark it yourself:** [`unchained/bench/`](unchained/bench) has the test sessions (`make-sessions.ps1` makes them
from FAF's own maps and AIs), `run-matrix.ps1` for one build, `ab-compare.ps1` for builds in turns,
`check-determinism.ps1`, and `ui-ab.ps1` for an in-game A/B (written, not run yet).

## Repository layout

| Path | What |
|---|---|
| `src/`, `render/`, `ui/`, `tools/`, `docs/` | the FA-Remaster engine: simulation, renderer, interface, build tools, docs |
| [`FA-Remaster-README.md`](FA-Remaster-README.md) | the engine's own README: its goals, how it is checked against the original, every option |
| [`unchained/bench/`](unchained/bench) | benchmark and determinism scripts, the test sessions |
| [`unchained/pgo/`](unchained/pgo) | PGO tool setup, training scripts, the profile the release is built with |
| [`unchained/package/`](unchained/package) | packaging script, install guides (EN, RU) |
| [`unchained/results/`](unchained/results) | `results.csv`, every benchmark log, fingerprints, in-game logs, engine stub lists |
| [`unchained/reports/ru/`](unchained/reports/ru) | the working reports (Russian): recon, plan, FAF check, results, install |
| [`unchained/assets/`](unchained/assets) | the README's charts (`make-charts.py` draws them from `results.csv`) and screenshot |

The engine's whole history is kept; FA-Unchained's own commits sit on top of it.

## Roadmap

1. **Mods.** Install popular mods, find the engine functions they call that aren't written yet, write them.
   Done for ten popular UI mods (v1.0.2: precompiled mod scripts load; none of the ten calls a stub).
2. **Lua.** Against M28, Lua takes ~60 % of a tick on one core: speed up the Lua VM and the engine calls M28 makes most.
3. **The serial half of big battles.** At 16,000 units, 51 % of a tick still runs on one core (unit script callbacks,
   orders, weapons): spread it over the cores in a fixed order, checked bit for bit.
4. **Saving**, through the replay (`InternalSaveGame`).
5. **Precompiled Vulkan shaders.**
6. **The `aiutilities.lua(3526)` AI error:** compare with the original executable, then fix it where it belongs.

Every speed-up is measured the same way (interleaved A/B, fingerprints) before it ships.

## Credits and licence

- **[FA-Remaster](https://github.com/invictus-1/FA-Remaster)** by invictus-1 and contributors: the engine (MIT). Its
  third-party components and their licences are listed in [FA-Remaster-README.md](FA-Remaster-README.md#licences).
- **[M28AI](https://github.com/maudlin27/M28AI)** by maudlin27. The bundled `mods/m28-variant` is a modified version
  under **CC BY-NC-SA 4.0** (non-commercial), with its own licence beside it.
- **DirectX Shader Compiler** by Microsoft (`dxcompiler.dll`, LLVM Release License), shipped with its licence.
- **LLVM 21.1.0** tools, used to make the PGO profile.
- **Gas Powered Games**, for Supreme Commander and Forged Alliance, and the **FAF community**, for keeping the game
  alive and its scripts maintained.

FA-Unchained's own work (build changes, scripts, results, packaging, docs) is MIT, like the engine: see
[LICENSE](LICENSE).

Supreme Commander and Forged Alliance are trademarks of their owners. FA-Unchained is a fan project, not made by,
affiliated with or endorsed by them, Gas Powered Games or FAF.

<p align="center"><sub>If FA-Unchained made your late game smoother, ⭐ the repo so other commanders find it.
Bugs and ideas go to <a href="https://github.com/sa1f3r/FA-Unchained/issues">issues</a>.</sub></p>

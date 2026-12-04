# unchained/: what FA-Unchained adds

Everything here is FA-Unchained's own: how the release is built, measured and packaged, and every result behind the
numbers in the [main README](../README.md). The engine itself is the rest of the repository.

Scripts carry the test machine's paths (`D:\my_games\fa-remaster`, `D:\my_games\fa-remaster-notes`,
`D:\my_games\tools` with a portable Python and `env.ps1`). Change them for your machine before running.

## bench/

| File | What it does |
|---|---|
| `make-sessions.ps1` | makes the test sessions from FAF's own map and AI files: `bs_*` (4 standard AIs), `b1_*` (4 × M28), `b3_*` (big battles from `b3_battle_4000.txt` / `b3_battle_16000.txt`), each in the original and the multicore order |
| `run-bench.ps1` | one headless run of `moho64`: ticks, mean, p50/p95/p99/max tick time, Lua share, peak memory |
| `run-matrix.ps1` | a set of runs for one build (`-Set full`, `ab`, `b3t12`…) appended to `results.csv` |
| `ab-compare.ps1` | several builds in turns (A B C D, A B C D), the method behind every published number |
| `compare.ps1` | a before/after markdown table from `results.csv` |
| `check-determinism.ps1` | runs two builds with `MOHO64_FINGERPRINT` and compares the fingerprint files byte by byte |
| `shader-tour.ps1` | windowed runs over the settings that need their own shaders, to fill `shaders_shipped` |
| `ui-ab.ps1` | an in-game A/B with graphics (uncapped frame rate, fast-forward, 20,000 frames). Written, not run yet |
| `prefs_high_8gb.prefs` | the "recommended for 8 GB" game settings used in the in-game runs |

## pgo/

| File | What |
|---|---|
| `make-pgo-tools.ps1` | sets up the PGO tools from the official LLVM 21.1.0 release (checksums checked): the profile runtime for zig's target and `llvm-profdata` |
| `train.ps1`, `train2.ps1` | the training runs with a `--pgo-generate` build: 7 games, then 4 more (other seeds than the measured games) |
| `moho64-v2.profdata` | the merged profile of all 11; the release is built with it (`--pgo-use`) |

## package/

`make-package.ps1` runs the engine's packager (`ui/tools/package.py program`), names the program `FA Unchained.exe`,
adds `INSTALL.txt` and `УСТАНОВКА.txt`, writes `install.cfg`, rewrites and verifies `manifest.json`, and zips it all.

## results/

- `results.csv`: one row per run. Columns: build label, scenario, simulation order, threads, ticks, mean / p50 / p95 /
  p99 / max tick time (ms), ticks per second, Lua's share of a tick (%), peak memory (MB), wall time, exit code, log.

  | Label | Build | Used |
  |---|---|---|
  | `before` | standard build, quiet sweep of threads and orders (12:49) | thread/order table, original-order row of the headroom chart |
  | `plain-ab1` | standard build, in the interleaved A/B | **baseline** of every chart |
  | `lto-ab1`, `lto-only` | LTO only | A/B context |
  | `pgo1-ab1` | LTO + PGO, first profile (7 games) | A/B context |
  | `pgo2-ab1` | LTO + PGO, final profile (11 games) | **FA-Unchained** in every chart |
  | `after` | LTO + PGO v1, run in blocks, not interleaved | **not used**: about 10 % off when repeated interleaved |

- `bench-logs/`: the log of every run in `results.csv`.
- `fingerprints/`: per-tick world fingerprints, standard build (`.plain.fp`) and FA-Unchained (`.opt.fp`): identical.
- `game-logs/`: in-game runs (`ui-live-*`) and the shader tour (`tour-*`).
- `engine-stubs/`: engine functions that are still stubs, and which of them FAF 3841's scripts call.
- `compile-logs/`: the build outputs of the measured builds.

## reports/ru/

The working reports, in Russian, as written during the work: recon of the engine (01), the optimisation plan with
its estimates (02), the FAF 3841 check (03), the results (04), install and use (05). Machine-specific paths are
left as they were, with the user name taken out.

## assets/

The README's charts, drawn from `results/results.csv` by `make-charts.py` in a light and a dark variant, and the
screenshot.

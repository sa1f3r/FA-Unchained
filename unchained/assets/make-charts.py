"""The README's charts, drawn straight from ../results/results.csv, each in a light and a dark variant.

    python make-charts.py

Rows used:
  plain-ab1  the standard build: FA-Remaster from the same source, built without LTO and PGO, interleaved A/B
  pgo2-ab1   the FA-Unchained build (LTO + PGO, profile v2), same interleaved A/B
  before     the standard build's quiet thread/order sweep (only the original single-thread order is taken from it)
Every run's own log is in ../results/bench-logs/.
"""
import csv, os
from statistics import mean

HERE = os.path.dirname(os.path.abspath(__file__))
CSV = os.path.join(HERE, "..", "results", "results.csv")

THEMES = {
    "light": dict(surface="#ffffff", ring="rgba(11,11,11,0.10)", ink="#191919", ink2="#666666", grid="#e7e7e7",
                  axis="#c2c2c2", up="#f47230", ours="#257de0"),
    "dark": dict(surface="#191919", ring="rgba(255,255,255,0.10)", ink="#efefef", ink2="#9c9c9c", grid="#303030",
                 axis="#474747", up="#e76624", ours="#338ced"),
}
FONT = "system-ui,-apple-system,'Segoe UI',Helvetica,Arial,sans-serif"
W = 760
PAD = 24
X0 = 262          # where the bars start
PLOT = 380        # bar length of 100%
MINUS = "−"

UP_NAME = "FA-Remaster, standard build"
OURS_NAME = "FA-Unchained (LTO + PGO)"


def rows():
    with open(CSV, encoding="utf-8") as f:
        return list(csv.DictReader(f))


def pick(rs, label, scenario, order, threads, col):
    v = [float(r[col]) for r in rs if r["label"] == label and r["scenario"] == scenario and r["order"] == order
         and int(r["threads"]) == threads and r["exit"] == "0"]
    if not v:
        raise SystemExit(f"no rows: {label} {scenario} {order} t{threads}")
    return mean(v), len(v)


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, s, size, fill, weight=400, anchor="start"):
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" font-weight="{weight}" fill="{fill}" '
            f'text-anchor="{anchor}">{esc(s)}</text>')


def bar(x, y, length, thick, fill):
    """A bar from the baseline x: square at the baseline, 4px rounded data end."""
    r = min(4.0, thick / 2, length)
    x1 = x + length
    return (f'<path d="M{x:.1f},{y:.1f} H{x1 - r:.1f} Q{x1:.1f},{y:.1f} {x1:.1f},{y + r:.1f} V{y + thick - r:.1f} '
            f'Q{x1:.1f},{y + thick:.1f} {x1 - r:.1f},{y + thick:.1f} H{x:.1f} Z" fill="{fill}"/>')


def head(t, title, subtitle, h):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{h}" viewBox="0 0 {W} {h}" '
            f'font-family="{FONT}" role="img" aria-label="{esc(title)}. {esc(subtitle)}">',
            f'<rect x="0.5" y="0.5" width="{W - 1}" height="{h - 1}" rx="12" fill="{t["surface"]}" stroke="{t["ring"]}"/>',
            text(PAD, 38, title, 18, t["ink"], 600),
            text(PAD, 60, subtitle, 13, t["ink2"])]


def legend(t, y):
    out, x = [], PAD
    for name, color in ((UP_NAME, t["up"]), (OURS_NAME, t["ours"])):
        out.append(f'<rect x="{x}" y="{y - 10}" width="12" height="12" rx="3" fill="{color}"/>')
        out.append(text(x + 18, y, name, 13, t["ink2"]))
        x += 18 + int(len(name) * 7.2) + 26
    return out


def fmt_ms(v):
    return f"{v:.2f} ms" if v < 10 else f"{v:.1f} ms"


def grouped(t, title, subtitle, groups, axis_title):
    """groups: (name, detail, upstream, ours). Bars as % of the upstream value; labels in ms."""
    thick, gap, pitch = 16, 4, 66
    top = 112
    h = top + len(groups) * pitch + 48
    out = head(t, title, subtitle, h) + legend(t, 88)
    plot_top, plot_bot = top - 8, top + len(groups) * pitch - 14
    for pct in (0, 25, 50, 75, 100):
        x = X0 + PLOT * pct / 100
        out.append(f'<line x1="{x:.1f}" y1="{plot_top}" x2="{x:.1f}" y2="{plot_bot}" '
                   f'stroke="{t["axis"] if pct == 0 else t["grid"]}" stroke-width="1"/>')
        out.append(text(x, plot_bot + 18, f"{pct}%", 12, t["ink2"], anchor="middle"))
    out.append(text(X0 + PLOT / 2, plot_bot + 40, axis_title, 12, t["ink2"], anchor="middle"))
    for i, (name, detail, up, ours) in enumerate(groups):
        y = top + i * pitch
        out.append(text(PAD, y + 15, name, 14, t["ink"], 600))
        out.append(text(PAD, y + 33, detail, 12, t["ink2"]))
        lu, lo = PLOT, PLOT * ours / up
        out.append(bar(X0 + 1, y, lu - 1, thick, t["up"]))
        out.append(bar(X0 + 1, y + thick + gap, lo - 1, thick, t["ours"]))
        out.append(text(X0 + lu + 8, y + 12.5, fmt_ms(up), 12.5, t["ink2"]))
        d = round((ours / up - 1) * 100)
        out.append(text(X0 + lo + 8, y + thick + gap + 12.5, fmt_ms(ours), 12.5, t["ink"], 600)
                   .replace("</text>", f'<tspan dx="7">{MINUS if d < 0 else "+"}{abs(d)}%</tspan></text>'))
    out.append("</svg>")
    return "\n".join(out) + "\n"


def headroom(t, items, realtime=10.0, vmax=45.0):
    """items: (name, detail, ticks per second, which build). One bar each, on one ticks-per-second axis."""
    title = "16,000-unit battle: how fast the simulation can run"
    subtitle = "Simulation ticks per second, higher is better. The game itself needs 10 per second."
    thick, pitch, top = 20, 58, 128
    h = top + len(items) * pitch + 64
    out = head(t, title, subtitle, h) + legend(t, 88)
    plot_top, plot_bot = top - 8, top + len(items) * pitch - 18
    scale = PLOT / vmax
    for v in (0, 10, 20, 30, 40):
        x = X0 + v * scale
        out.append(f'<line x1="{x:.1f}" y1="{plot_top}" x2="{x:.1f}" y2="{plot_bot}" '
                   f'stroke="{t["axis"] if v == 0 else t["grid"]}" stroke-width="1"/>')
        out.append(text(x, plot_bot + 18, str(v), 12, t["ink2"], anchor="middle"))
    out.append(text(X0 + PLOT / 2, plot_bot + 40, "simulation ticks per second", 12, t["ink2"], anchor="middle"))
    for i, (name, detail, v, who) in enumerate(items):
        y = top + i * pitch
        out.append(text(PAD, y + 7, name, 14, t["ink"], 600))
        out.append(text(PAD, y + 25, detail, 12, t["ink2"]))
        out.append(bar(X0 + 1, y - 4, v * scale - 1, thick, t["ours" if who == "ours" else "up"]))
        out.append(text(X0 + v * scale + 8, y + 10.5, f"{v:.1f} ticks/s", 12.5, t["ink"],
                        600 if who == "ours" else 400))
    # the real-time line goes over the bars, with its label in the gap above the first bar
    xr = X0 + realtime * scale
    out.append(f'<line x1="{xr:.1f}" y1="{plot_top - 4}" x2="{xr:.1f}" y2="{plot_bot}" stroke="{t["ink"]}" '
               f'stroke-width="1.5"/>')
    out.append(text(xr + 6, plot_top + 1, "game speed (10/s)", 11.5, t["ink2"]))
    out.append("</svg>")
    return "\n".join(out) + "\n"


def main():
    rs = rows()
    scen = [("Skirmish, 4 standard AIs", "Seton's Clutch, 15 min, 12 threads", "bs_4xadaptive", 12),
            ("Battle, 16,000 units", "12 threads", "b3_16000", 12),
            ("Skirmish, 4 × M28 AI", "Seton's Clutch, 15 min, 6 threads", "b1_4xm28", 6),
            ("Skirmish, 4 × M28 AI", "Seton's Clutch, 15 min, 12 threads", "b1_4xm28", 12)]
    for col, fname, title in (("mean_ms", "bench-mean", "Simulation time per tick: average"),
                              ("p99_ms", "bench-p99", "Simulation time per tick: slowest 1% (p99)")):
        groups = []
        for name, detail, sc, th in scen:
            up, nu = pick(rs, "plain-ab1", sc, "parallel", th, col)
            ours, no = pick(rs, "pgo2-ab1", sc, "parallel", th, col)
            groups.append((name, detail, up, ours))
            print(f"{fname} {sc} t{th}: upstream {up:.3f} ({nu} runs)  ours {ours:.3f} ({no} runs)  "
                  f"{(ours / up - 1) * 100:+.1f}%")
        for mode, t in THEMES.items():
            svg = grouped(t, title, "Lower is better. Same games, same seed, builds run in turns (interleaved A/B).",
                          groups, "tick time, % of the standard build's")
            with open(os.path.join(HERE, f"{fname}-{mode}.svg"), "w", encoding="utf-8", newline="\n") as f:
                f.write(svg)
    orig, _ = pick(rs, "before", "b3_16000", "original", 1, "mean_ms")
    up, _ = pick(rs, "plain-ab1", "b3_16000", "parallel", 12, "mean_ms")
    ours, _ = pick(rs, "pgo2-ab1", "b3_16000", "parallel", 12, "mean_ms")
    items = [("Original order, one core", "standard build, 1 thread", 1000 / orig, "up"),
             ("Multicore", "standard build, 12 threads", 1000 / up, "up"),
             ("Multicore", "FA-Unchained, 12 threads", 1000 / ours, "ours")]
    for name, detail, v, _ in items:
        print(f"headroom {name} / {detail}: {v:.1f} ticks/s")
    for mode, t in THEMES.items():
        with open(os.path.join(HERE, f"headroom-{mode}.svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(headroom(t, items))


if __name__ == "__main__":
    main()

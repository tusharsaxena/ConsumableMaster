# Capture — 20261210-120233

What the client printed, copied out of the debug console at the end of the run (the report and the
dump, read from the `/cm perf` panel or its verbs). The report, the run log and the dump line are unedited, with the client's own
`HH:MM:SS | [Tag]` prefixes kept: they are timestamps, and the gaps between the lifecycle lines are
facts about the capture. The JSON record the summary was built from is beside it in
[`dump.json`](dump.json).

## The report

```
12:02:33 | [Perf] capture: 2026-12-10 11:59  (ConsumableMaster, schema 2, v1.8.0)
12:02:33 | [Perf] who:       Traxex-, level 48 Hunter Hunter
12:02:33 | [Perf] where:     Desolace
12:02:33 | [Perf] group:     solo
12:02:33 | [Perf] active:       31.3s    4408 frames   140.9 fps    7.10 ms/frame
12:02:33 | [Perf] suspended:    41.1s    7548 frames   183.6 fps    5.45 ms/frame
12:02:33 | [Perf] delta:                                                   +1.65 ms/frame
12:02:33 | [Perf]
12:02:33 | [Perf] bucket            calls   total ms       ms/s    max ms
12:02:33 | [Perf] cooldown             32       4.92      0.157     0.336
12:02:33 | [Perf] recompute             3      21.44      0.685     7.895
```

No `(buckets nest: …)` footer was printed: neither declared bucket carries a `within`
(`core/PerfSetup.lua:134-137`), so there was no nesting to warn about.

## The run log

The capture's provenance (`performance-§7`): how a reader checks that both arms were combat-gated,
that arm B really was suspended, and whether anything landed between the arms. Debug logging was off during the run, so these are the only lines the run
printed; every one is `[Perf]`, which is routed through the ungated `DL.AddLine`
(`core/PerfSetup.lua:123`).

```
11:59:56 | [Perf] run started — 2026-12-10 11:59
11:59:56 | [Perf] who:       Traxex-, level 48 Hunter Hunter
11:59:56 | [Perf] where:     Desolace
11:59:56 | [Perf] group:     solo
11:59:56 | [Perf] perf run STARTED — 2026-12-10 11:59
11:59:57 | [Perf] experiment A armed (addon active) — waiting for combat
12:00:05 | [Perf] Experiment A RECORDING — combat started
12:00:36 | [Perf] Experiment A ENDED — 31.3s, 4408 frames, 140.9 fps
12:01:30 | [Perf] addon SUSPENDED — inert
12:01:30 | [Perf] experiment B armed (addon SUSPENDED) — waiting for combat
12:01:35 | [Perf] Experiment B RECORDING — combat started
12:02:16 | [Perf] Experiment B ENDED — 41.1s, 7548 frames, 183.6 fps
12:02:31 | [Perf] run finished — A 31.3s / 4408 frames, B 41.1s / 7548 frames
12:02:31 | [Perf] addon RESUMED — events and frames restored
12:02:31 | [Perf] perf run FINISHED — saved; `Report` or `Dump` in the panel to read it, `/reload` to flush it to SavedVariables
```

## The dump line

```
12:02:33 | [Perf] {"addon":"ConsumableMaster","buckets":{"cooldown":{"calls":32,"maxMs":0.3358,"totalMs":4.9197},"recompute":{"calls":3,"maxMs":7.8952,"totalMs":21.4360}},"context":{"character":"Traxex","class":"Hunter","group":"solo","level":48,"realm":"","spec":"Hunter","subZone":"","zone":"Desolace"},"fps":{"active":{"avgFps":140.8757,"frames":4408,"msPerFrame":7.0985,"seconds":31.2900},"deltaMsPerFrame":1.6522,"suspended":{"avgFps":183.6139,"frames":7548,"msPerFrame":5.4462,"seconds":41.1080}},"interface":16001,"label":"2026-12-10 11:59","schema":2,"source":"ingame","timestamp":1796884353,"version":"1.8.0"}
```

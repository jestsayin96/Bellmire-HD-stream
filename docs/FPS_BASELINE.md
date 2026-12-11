# FPS Baseline — Bellmire HD performance tracking

Format: one row per measurement cycle. Captured from `[PROF]` + `Project FPS:`
lines in Godot stdout. Higher-is-better columns: `FPS avg`, `FPS peak`.
Lower-is-better: `_process ms`, `_physics ms`.

| Cycle | Commit (laptop) | FPS avg | FPS peak | FPS floor | _process ms | _physics ms (tick) | Notes |
|-------|-----------------|---------|----------|-----------|-------------|---------------------|-------|
| SV-170 r1+r2+r3 (Mr.E) | c974e5754 | ~20 | 25 | 17 | — | — | Mobile renderer + shadow 1024/scale 0.6/LOD 4 + print_fps (first clean parse) |
| SV-171 ECO-DIAG (Mr.E) | 282826248 | ~20 | 25 | 17 | — | — | diagnostic only, no perf change |
| SV-171 r4 (Mr.E) | 2267480a6 | ~30 | 42 | 22 | 30 | 25 | +sun shadow off +positional atlas 0 +real vsync off |
| SV-171 r5 (Mr.E) | cbd147f4e | ~30 | 42 | 22 | 30 | 25 | scaling mode 1→0 (grain fix, visual), PROF probe added |
| SV-171 r6 (Mr.E) | ad8a90706 | ~38-40 | 45 | 28 | 30 | 20 | physics_ticks 30→20 (REGRESSED anim smoothness) |
| SV-171 r7 (Mr.E) | 53845510c | ~31 | 40 | 19 | 31 | 24 | REVERTED r6 phys ticks, scale 1.0, sun shadow on — TL-160 measured (38 FPS samples, 7 PROF) |
| TL-160 T3 | 4bcfaf8ec | ~31 | 36 | 20 | 36 | 28* | off_wagons skip-when-still (townsfolk.gd). Flat vs r7 — wagon shove already cheap. *one 163ms physics spike skews avg |
| SV-172 T2 (TL-161 measured) | 095f298ec | ~32 | 38 | 25 | 27* | 27 | HudDock.spot + Spotlight.of metadata cache. _process down ~4ms vs r7 (31→27). FPS +1 (30.7→31.8). *skip startup PROF; all-4 avg=29.5. Keep: net positive. |
| TL-161 T6 | 89e26985e | ~34 | 40 | 25 | 29 | 27 | Pane mesh_lod_threshold 4.0→8.0. draw_calls floor 3636→3149 (-500). prims floor 2.36M→1.95M. FPS +1.8 vs T2. Keep. |
| SV-173 T7 | 5ed0821a8 | ~33 | 37 | 22 | — | — | Pane cam.far 150m→100m on bits/subs/points. 17-sample steady headless: avg 32.7 (vs T6 33.6), floor 22 (vs 25), peak 37 (vs 40). All three slightly worse — within noise but trending wrong. **REVERTED** (c406be9a6 main / 1b38ac935 laptop). Panes update 1/3 frames so far-clip savings are diluted; 150m likely wasn't fill-bound. |

Target: FPS ≥ 60 sustained. **Real bottleneck per TL-162 profiler: CPU-side
rendering (~25 ms/frame) for 3000-5000 draw calls.** GDScript `_process` is
only 1.4 ms/frame — already 4% of the frame budget. Further script
micro-opts cannot close the gap; path forward is mesh-merging / MultiMesh
for many-instance nodes (townsfolk, buildings), more aggressive distance
culling, OR Mr. E's call to ship at ~34 FPS and label the stream pre-alpha.

## Next cycle(s): autonomous work starts after SV-171 r7

See `docs/SV_AUTONOMOUS_PLAYBOOK.md` for the iteration loop and target
priority (T1 ChronicleScroll cache → T2 HudDock.spot rate-limit →
T3 off_wagons skip-when-still → T4 river_dist cache → ...).

Each autonomous cycle appends one row here with the measured delta.
| TL-162 profiler | 11 Dec 04:17 | ProcTimer instrumented 10 scripts | 135 headless | n/a | n/a | _process total ~1.4ms/frame; rendering ~25ms is bottleneck |

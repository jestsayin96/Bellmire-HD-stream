# PROC_TIMER PROFILER RESULTS — TL-162 (11 Dec ~04:17 CT)

## Setup
- ProcTimer autoload added to project.godot
- Instrumented 10 key _process scripts: town, townsfolk, spotlight,
  economy, valley, rts_camera, auto_director, raids, monster, growth
- Godot headless 70-second run, 6 × 5-second reporting intervals

## Per-script _process Cost (steady-state, reports 2-6)

| Script       | ms/frame (avg) | calls/5s   | Notes                           |
|-------------|----------------|------------|---------------------------------|
| townsfolk   | 0.74           | ~100k      | 155 entities × 0.005ms each     |
| town        | 0.21           | ~650       | Single call per frame           |
| rts_camera  | 0.19           | ~650       | Camera movement + tracking      |
| spotlight   | 0.17           | ~650       | Lane tick + follow + cheap pass |
| economy     | 0.09           | ~650       | Treasury/stock/chatter          |
| valley      | 0.01           | ~650       | Traveller spawning (negligible) |
| growth      | 0.00           | ~650       | Scaffold expiry (negligible)    |
| auto_director | (not running) | 0        | Inactive in headless            |
| raids       | (not running)  | 0          | No active raid in headless      |
| monster     | (not running)  | 0          | No monsters spawned             |

## Key Numbers

- **Total instrumented _process: ~1.4 ms/frame**
- **Headless frame time: 7.4 ms (135 FPS)**
- **On-screen frame time: ~33 ms (30 FPS)**
- **Rendering overhead: ~25 ms/frame** (33 - 7.4 = 25.6 ms)

## Conclusion

The GDScript _process methods are NOT the bottleneck. At ~1.4 ms/frame
total, they consume only 4% of the on-screen frame budget. The remaining
~25 ms is CPU-side rendering work (culling, draw call submission,
material setup) for the ~3000-5000 draw calls the scene generates.

**Further GDScript _process optimization is a dead end for FPS.**

The path to higher FPS requires reducing rendering workload:
1. Fewer draw calls (mesh merging, more aggressive LOD culling)
2. Simpler materials on distant objects
3. Reducing the number of visible objects (occlusion, more aggressive
   distance culling)
4. Or accepting ~34 FPS as the floor for this scene complexity

## Raw Data
See proc_timer_raw.log for full Godot stdout capture.

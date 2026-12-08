# CLAUDE.md

## What this is
DIRECT (Cao, Cao, Yuan, Xie, IEEE RA-L 2022): quadrotor trajectory generation inside a
safe flight corridor (sequence of convex polytopes) with a constrained Differential Dynamic
Programming (DDP) solver that jointly optimises Bezier/polynomial segments and segment
durations. It is built on top of HKUST Teach-Repeat-Replan (TRR), which is also the baseline
(OOQP spatial QP + Mosek conic time-optimisation). ROS 1 (Kinetic/Melodic), catkin, C++.

## Layout
- `global_planner/` (package `trr_global_planner`): `tr_node`
  - `src/teach_repeat_planner.cpp` main node: map/odom/goal callbacks, corridor generation,
    `fastTrajPlanning()` = DIRECT (two DDP stages: feasibility "line/zero init" then full
    optimisation), `trajPlanning()` = TRR baseline; benchmark mode via params
    `write_corridor` / `read_corridor` (writes `/home/dji/comparisons/alg<alg_id>path<id>`).
  - `src/ddp_optimizer.cpp` DIRECT's constrained DDP (interior-point/filter style, Eigen only).
  - `src/spatial_optimizer.cpp` (OOQP + MA27), `src/temporal_optimizer.cpp` (Mosek 8.1): TRR.
  - `src/utils/random_complex_generator.cpp` random forest map; `a_star.cpp`; `poly_utils.cpp` (cdd, glpk).
  - `third_party/mosek` bundled Mosek 8.1 headers + libs (runtime licence needed), eigen-cdd, quickhull.
- `polyhedron_generator/` corridor inflation (CPU; CUDA optional, off).
- `simulation/`, `utils/` TRR's SO(3) quadrotor simulator, controllers, msgs, DecompRos, odom viz.
- `installation/OOQP.zip` OOQP sources (needs HSL MA27, not included).
- `simulation.sh` README demo: simulator + map generator + planner (+ RViz, click a 2D Nav Goal).

## Build (native)
Ubuntu 18.04 + ROS Melodic; apt: libglpk-dev libcdd-dev libf2c2-dev gfortran libblas-dev
liblapack-dev libarmadillo-dev libnlopt-dev; build MA27 (HSL, registration) then OOQP
(`./configure CXXFLAGS=-std=gnu++98; make; make install_headers install_libs`); `catkin_make`.

## Docker (replication)
- `Dockerfile` (osrf/ros:melodic-desktop-full): builds OOQP from the bundled zip against
  `docker/ma27_stub.c` (stub symbols that abort if called: DIRECT never calls OOQP, only TRR does),
  sets LD_LIBRARY_PATH to the bundled Mosek libs, `catkin_make -j3`.
- `docker/benchmark.launch`: map generator + `tr_node` with write+read corridor and `alg_id`
  (0 = DIRECT). `docker/run_demo.bash`: roscore on port 11697, static odom, one goal ->
  134-polytope corridor (seed 201) -> DIRECT on the first N = 2..64 polytopes.
  `docker/summarize.py` prints the per-N table and `[demo] RESULT: PASS|FAIL`.
- Build: `docker build -t osrr/ntu-caokun__direct:demo .`
- Run: `docker run --rm --cpus=3 --name osrr_direct osrr/ntu-caokun__direct:demo` (~2 min).
- The TRR baseline (alg_id 1, or the interactive click demo, which runs DIRECT then TRR) needs a
  real `libma27.a` (rebuild OOQP) and `/root/mosek/mosek.lic`.

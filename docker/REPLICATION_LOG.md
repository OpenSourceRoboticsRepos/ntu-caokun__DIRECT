---
venue: RAL
year: 2022
repo: ntu-caokun__DIRECT
url: https://github.com/ntu-caokun/DIRECT
commit: f3c0fe8
paper: "DIRECT: A Differential Dynamic Programming Based Framework for Trajectory Generation"
languages: C++, Python
ros: ROS 1 Melodic
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/ma27_stub.c, docker/benchmark.launch, docker/run_demo.bash, docker/summarize.py
base_image: osrf/ros:melodic-desktop-full
gpu_required: "no"
data: synthetic
demo: headless benchmark from the repo's write/read-corridor mode; random forest map, one 134-polytope corridor (seed 201), DIRECT DDP run on the first N=2..64 polytopes
run_command: docker build -t osrr/ntu-caokun__direct:demo . && docker run --rm --cpus=3 --name osrr_direct osrr/ntu-caokun__direct:demo
result: partial
result_detail: "DIRECT solved 63 corridor problems (N=2..64 polytopes): 51/63 feasible, 0.20 s mean / 0.44 s max solve time, 19% shorter flight time than the initial allocation; TRR baseline not runnable (HSL MA27 and Mosek licence need registration); paper tables not checked"
fixes: OOQP built with -std=gnu++98 (std::hash clash) and install_headers/install_libs (docs need pdflatex); stub libma27.a so OOQP/tr_node link without HSL MA27; LD_LIBRARY_PATH to bundled Mosek 8.1 libs; mkdir /home/dji/comparisons (hard-coded output path); headless launch + static odom + scripted goal instead of RViz/simulator
image_size: 2.9 GB
build_minutes: 2
work_minutes: 45
date: "2026-12-07"
---

## Summary
DIRECT (DDP-based trajectory generation inside polytope flight corridors, built on HKUST
Teach-Repeat-Replan) builds on ROS Melodic in Docker. The demo uses the benchmark mode in the
code (`write_corridor` + `read_corridor`). It generates a 134-polytope corridor on the random
forest map and runs DIRECT on the first N = 2..64 polytopes. All 63 problems return a
trajectory. On 51 of them the feasibility (phase-1) DDP succeeds and the final terminal error is
small. On the other 12 (N = 50..59, 61, 63) phase 1 hits its iteration limit and the terminal
error stays large (~3e4). Solve times are 2 ms to 0.44 s.

The paper's baseline is TRR (OOQP + HSL MA27 for the spatial QP, Mosek 8.1 for time
optimisation). Both licensed parts need a registration download (HSL MA27 personal licence,
Mosek academic licence), so the baseline cannot run here. The image links a stub MA27, and TRR
aborts when it reaches it. I could not get the paper full text (IEEE Xplore only; no arXiv copy
found), so I did not compare against the paper's numbers. Result: partial.

## Repository
- `global_planner/` (`trr_global_planner`, node `tr_node`): `ddp_optimizer.cpp` is DIRECT
  (Eigen only). `spatial_optimizer.cpp` (OOQP/MA27) and `temporal_optimizer.cpp` (Mosek) are
  the TRR baseline. `teach_repeat_planner.cpp` is the node: on a goal it runs
  `fastTrajPlanning` (DIRECT) and then `trajPlanning` (TRR). It also has a corridor
  write/read benchmark mode that writes `/home/dji/comparisons/alg<id>path<id>`.
- `polyhedron_generator/` (corridor inflation, CPU path), `simulation/` and `utils/` (TRR's
  simulator, controllers, msgs, DecompRos), `installation/OOQP.zip`. Bundled Mosek 8.1 libs.
- No Dockerfile, tests or data. The README demo is interactive (RViz click).

## Steps
1. Read the README, CMake files, launch files and node. DIRECT's DDP never calls OOQP or
   Mosek, but `tr_node` links both. MA27 (HSL) is not in the repo: TRR's README says to request
   it from HSL with a personal-licence registration. Mosek needs `~/mosek/mosek.lic` (academic
   registration).
2. Dockerfile on `osrf/ros:melodic-desktop-full` with the apt deps (glpk, cdd, f2c, gfortran,
   blas/lapack, armadillo, nlopt). `docker/ma27_stub.c` provides `ma27id_/ad_/bd_/cd_`, which
   print a message and abort. It is archived as `/usr/local/lib/libma27.a` for OOQP.
3. OOQP build error: `src/Readers/hash.C ... reference to 'hash' is ambiguous` (C++14
   `std::hash`). Fixed with `CXXFLAGS=-std=gnu++98`.
4. `make install` failed on the docs (`pdflatex: not found`). Fixed by running
   `make install_headers install_libs` instead.
5. `catkin_make -j3` builds the whole workspace in ~1 min with no source changes.
   `LD_LIBRARY_PATH` points at the bundled Mosek libs.
6. Demo: `docker/benchmark.launch` starts the map generator from the upstream launch file and
   `tr_node` with the upstream parameters plus write/read corridor and `alg_id`.
   `run_demo.bash` starts roscore on port 11697 and publishes a static odom at (-8,-8,2) plus one
   goal. The node then grows the seed-201 corridor (134 polytopes), receives it back and runs
   DIRECT for N = 2..64. It also creates the hard-coded `/home/dji/comparisons`.
   `summarize.py` prints the table. My PASS rule, set after the first run: at least 60 problems
   solved and at least 75% of them feasible and converged.
7. Ran it twice with identical tables (deterministic seeds). Host load average was ~2.5–2.8 on
   16 cores, container capped at 3 CPUs.
8. Baseline check (`-e ALG_ID=1`): `tr_node` aborts at
   `[ma27_stub] ma27id called: HSL MA27 is not available in this image`, as expected.

## Result
```
[log] generated 201 -th corridor with 134 polytopes
[log] received recorded corridor msg path_id: 201 with 134 polytopes
[demo] N    comp[s]   T_opt[s]  T_init[s] rtn0  rtn   iters jerk       termNorm
[demo] 2    0.0018    2.93      4.08      2     1     12    13.3       4.78e-02
[demo] 10   0.0204    7.16      14.44     2     1     31    19.1       3.16e-02
[demo] 20   0.1265    21.57     27.52     2     0     128   7.66       1.44e+00
[demo] 30   0.1846    33.89     47.66     2     0     128   11.5       1.81e+00
[demo] 40   0.2236    52.68     60.52     2     0     123   15.3       1.79e+00
[demo] 49   0.3035    60.04     68.88     2     0     137   15.4       1.68e-01
[demo] 50   0.2893    69.76     69.76     0     0     150   13         5.03e+04  <- not feasible/converged
[demo] 60   0.3822    71.65     76.56     2     0     146   13.2       1.74e-01
[demo] 64   0.4228    74.83     79.80     2     0     144   13         5.54e-01
[demo] polytope counts: 2..64 (63 problems), feasible+converged: 51/63
[demo] DIRECT comp time: mean 0.1946 s, median 0.2000 s, max 0.4228 s
[demo] optimised/initial total time ratio: mean 0.810
[demo] RESULT: PASS
```
(Excerpt. The full 63-row table is printed by the container. Second run: mean 0.2003 s, max
0.4449 s, same feasibility pattern. Load average ~2.8.) In the table, rtn0 = 2 means the
phase-1 DDP found a feasible trajectory; rtn = 1 means it converged and 0 means it hit the
iteration limit.

## How to reproduce
```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/ntu-caokun__DIRECT.git
cd ntu-caokun__DIRECT
docker build -t osrr/ntu-caokun__direct:demo .
docker run --rm --cpus=3 --name osrr_direct osrr/ntu-caokun__direct:demo
# TRR baseline (fails without licences): add -e ALG_ID=1
```
To run the baseline you need to:
- obtain HSL MA27, replace `/usr/local/lib/libma27.a` with it and rebuild OOQP and the workspace;
- mount a Mosek licence at `/root/mosek/mosek.lic`.

## Limitations / notes
- The main claim of the paper is speed and quality against TRR (and other optimisers). The TRR
  baseline cannot run without HSL MA27 and a Mosek licence. Both are free for academics but
  need personal registration, so the comparison was not reproduced.
- I could not get the paper's tables, so the numbers above are not checked against the paper.
- Phase-1 failures for N = 50..59, 61, 63 are what the upstream code produces with the upstream
  parameters. The node only logs `failed` and continues. I did not tune anything.
- The 75% PASS threshold is my own choice, set after seeing the first run.
- No GPU: CUDA corridor generation is off upstream. RViz and the simulator (`simulation.sh`)
  are built but not exercised headless.

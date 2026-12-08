#!/usr/bin/env python3
"""Summarise tr_node benchmark output (/home/dji/comparisons/alg<id>path<pid>).
Columns written by teach_repeat_planner.cpp (alg 0 = DIRECT/DDP):
 N compTime[s] allocTime_sum[s] initAllocTime_sum[s] rtn0 iter0 jerk0 rtn iter jerk terminalNorm flag
rtn0 == 2: phase-1 (feasibility, 'zero init') DDP found a feasible trajectory;
rtn: 1 converged feasible, 0 iteration limit/optimality, -3 negative time, -4 backward pass stalled;
flag -1: some segment got a negative duration."""
import sys
path, alg = sys.argv[1], sys.argv[2]
try:
    rows = [list(map(float, l.split())) for l in open(path) if l.strip()]
except FileNotFoundError:
    print("[demo] no result file", path); print("[demo] RESULT: FAIL"); sys.exit(1)
print("[demo] %-4s %-9s %-9s %-9s %-5s %-5s %-5s %-10s %-9s" % (
    "N", "comp[s]", "T_opt[s]", "T_init[s]", "rtn0", "rtn", "iters", "jerk", "termNorm"))
ok = 0
for r in rows:
    good = r[4] == 2 and r[7] >= 0 and r[11] == 0
    ok += good
    print("[demo] %-4d %-9.4f %-9.2f %-9.2f %-5d %-5d %-5d %-10.3g %-9.2e %s" % (
        r[0], r[1], r[2], r[3], r[4], r[7], r[5] + r[8], r[9], r[10], "" if good else "<- not feasible/converged"))
n = len(rows)
if n:
    import statistics as st
    ct = [r[1] for r in rows]
    print("[demo] polytope counts: %d..%d (%d problems), feasible+converged: %d/%d" % (rows[0][0], rows[-1][0], n, ok, n))
    print("[demo] DIRECT comp time: mean %.4f s, median %.4f s, max %.4f s" % (st.mean(ct), st.median(ct), max(ct)))
    tr = [r[2] / r[3] for r in rows if r[3] > 0]
    print("[demo] optimised/initial total time ratio: mean %.3f" % st.mean(tr))
# PASS: >= 60 problems solved and >= 75% of them phase-1 feasible + converged
print("[demo] RESULT: %s" % ("PASS" if n >= 60 and ok >= 0.75 * n else "FAIL"))

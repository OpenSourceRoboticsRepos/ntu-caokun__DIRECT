#!/bin/bash
# Headless DIRECT benchmark: corridor generation + DDP trajectory generation on N=2..64 polytopes.
set -u
source /ws/devel/setup.bash
export ROS_MASTER_URI=${ROS_MASTER_URI:-http://localhost:11697}
PORT=${ROS_MASTER_URI##*:}
ALG=${ALG_ID:-0}
OUT=/home/dji/comparisons/alg${ALG}path201
TIMEOUT=${DEMO_TIMEOUT:-900}
mkdir -p /home/dji/comparisons && rm -f "$OUT"
LOG=/tmp/demo_log.txt

roscore -p "$PORT" > /tmp/roscore.log 2>&1 &
sleep 4
roslaunch /ws/src/DIRECT/docker/benchmark.launch alg_id:=$ALG > $LOG 2>&1 &
LPID=$!
sleep 5
# static odometry at the corridor start point (the planner needs one odom message)
rostopic pub -r 10 /drone_1/visual_slam/odom nav_msgs/Odometry \
  "{header: {frame_id: map}, pose: {pose: {position: {x: -8.0, y: -8.0, z: 2.0}, orientation: {w: 1.0}}}}" > /dev/null 2>&1 &
OPID=$!
# wait for the map (published at 0.5 Hz) to reach tr_node
timeout 30 rostopic echo -n 1 /random_complex/global_map/header > /dev/null 2>&1
sleep 6
echo "[demo] sending goal (triggers corridor generation + benchmark, alg_id=$ALG)"
rostopic pub -1 /move_base_simple/goal geometry_msgs/PoseStamped \
  "{header: {frame_id: map}, pose: {position: {x: 5.0, y: 5.0, z: 1.5}, orientation: {w: 1.0}}}" > /dev/null 2>&1

T0=$(date +%s)
while true; do
  n=$( [ -f "$OUT" ] && wc -l < "$OUT" || echo 0 )
  if ! kill -0 $LPID 2>/dev/null; then echo "[demo] tr_node exited"; break; fi
  if grep -q "received recorded corridor" $LOG && [ "$n" -ge 63 ]; then break; fi
  if [ $(( $(date +%s) - T0 )) -gt $TIMEOUT ]; then echo "[demo] timeout"; break; fi
  sleep 2
done
sleep 1
grep -E "generated .* corridor|received recorded corridor" $LOG | sed 's/^/[log] /'
kill $OPID $LPID 2>/dev/null; sleep 2; pkill -f roscore; pkill -f rosmaster; sleep 1
python3 /ws/src/DIRECT/docker/summarize.py "$OUT" "$ALG"

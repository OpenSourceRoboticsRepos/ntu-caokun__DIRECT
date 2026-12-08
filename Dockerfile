# DIRECT (RA-L 2022): DDP-based trajectory generation in polytope corridors, on ROS Melodic.
#
# Build:  docker build -t osrr/ntu-caokun__direct:demo .
# Demo (headless, self-terminating, ~1-3 min):
#         docker run --rm --cpus=3 --name osrr_direct osrr/ntu-caokun__direct:demo
#   -> random forest map, a 105+-polytope flight corridor (seed 201), DIRECT run on the
#      first N = 2..64 polytopes; prints a per-N table and "[demo] RESULT: PASS|FAIL".
#   Options: -e ROS_MASTER_URI=http://localhost:11697 (default; master port), -e DEMO_TIMEOUT=900
#
# Interactive RViz demo from the README (click a 2D Nav Goal; X11 host):
#         xhost +local:docker
#         docker run --rm -it --cpus=3 -e DISPLAY=$DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix \
#             osrr/ntu-caokun__direct:demo bash -c "source /ws/devel/setup.bash && roscore -p 11697 & sleep 3; \
#             export ROS_MASTER_URI=http://localhost:11697; bash /ws/src/DIRECT/simulation.sh"
#   NOTE: a click runs DIRECT and then the Teach-Repeat-Replan (TRR) baseline; TRR needs HSL MA27
#   (registration-only) and a Mosek licence, so this image links a stub MA27 that aborts when called.
#   With a real libma27.a, rebuild OOQP (see below) and put mosek.lic in /root/mosek/.
FROM osrf/ros:melodic-desktop-full

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        gfortran libblas-dev liblapack-dev libf2c2-dev libglpk-dev glpk-utils libcdd-dev \
        libarmadillo-dev libnlopt-dev unzip python-catkin-tools ros-melodic-joy \
    && rm -rf /var/lib/apt/lists/*

COPY . /ws/src/DIRECT

# OOQP (bundled zip) against a stub MA27 (HSL MA27 cannot be redistributed; DIRECT itself never calls it)
RUN gcc -O2 -c /ws/src/DIRECT/docker/ma27_stub.c -o /tmp/ma27_stub.o \
    && ar rcs /usr/local/lib/libma27.a /tmp/ma27_stub.o \
    && cd /tmp && unzip -q /ws/src/DIRECT/installation/OOQP.zip \
    && cd /tmp/OOQP && MA27LIB=/usr/local/lib/libma27.a ./configure CXXFLAGS="-O2 -std=gnu++98" > /tmp/ooqp_configure.log \
    && make -j3 > /tmp/ooqp_make.log 2>&1 || (tail -40 /tmp/ooqp_make.log; false) \
    && make install_headers install_libs > /dev/null && rm -rf /tmp/OOQP

# Mosek 8.1 libraries are bundled in global_planner/third_party; make them findable at runtime
ENV LD_LIBRARY_PATH=/ws/src/DIRECT/global_planner/third_party/mosek/lib/mosek8_1

RUN cd /ws && . /opt/ros/melodic/setup.sh \
    && catkin_make -j3 -DCMAKE_BUILD_TYPE=Release > /tmp/catkin_make.log 2>&1 || (tail -60 /tmp/catkin_make.log; false)

RUN chmod +x /ws/src/DIRECT/docker/run_demo.bash
ENV ROS_MASTER_URI=http://localhost:11697
WORKDIR /ws
CMD ["/ws/src/DIRECT/docker/run_demo.bash"]

# Replication Dockerfile for arc-l/rvg (ICRA 2025):
#   "Asymptotically-Optimal Multi-Query Path Planning for a Polygonal Robot"
#   (Rotation-stacked Visibility Graph, RVG). CPU only, no ROS.
#
# Build (from the repo root):
#   docker build --progress=plain -t osrr/arc-l__rvg:demo .
# Run the headless demo (C++ planner on bundled configs + Python bindings):
#   docker run --rm --name osrr_rvg -v $PWD/out:/out osrr/arc-l__rvg:demo
# Prints "[demo] RESULT: PASS|FAIL"; figures are written to /out if mounted.
#
# Notes:
# - The git submodules (CGAL 5.6.x, pybind11) are empty in a plain clone; they
#   are fetched here at the exact commits pinned by the upstream superproject.
# - Upstream CMake adds -march=native, so the image is tuned for the build host.
# - Build parallelism is capped with JOBS (default 3).
FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive
ARG JOBS=3
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates \
        libboost-all-dev libgmp-dev libmpfr-dev libtinyxml2-dev libeigen3-dev \
        python3 python3-dev python3-numpy python3-matplotlib python3-pil \
    && rm -rf /var/lib/apt/lists/*

ENV MPLBACKEND=Agg
WORKDIR /rvg
COPY CMakeLists.txt setup.py rvg.pyi py.typed pacman.py README.md ./
COPY cmake ./cmake
COPY Configs ./Configs
COPY Main ./Main
COPY OMPL ./OMPL
COPY Python ./Python
COPY Utils ./Utils
COPY VisibilityGraph ./VisibilityGraph
COPY python-example ./python-example
COPY scripts ./scripts

# Submodules at the commits pinned by upstream HEAD (ce1118b)
RUN set -e; fetch() { mkdir -p "$1" && cd "$1" && git init -q && git remote add origin "$2" \
        && git fetch -q --depth 1 origin "$3" && git checkout -q FETCH_HEAD && rm -rf .git && cd /rvg; }; \
    fetch extern/CGAL     https://github.com/CGAL/cgal.git        9911b4e23e4503c58a2261ee60c152cbc884a1a3; \
    fetch extern/pybind11 https://github.com/pybind/pybind11.git  b70b8eb332fadf55d7e22b492da0e954c1a4fcb7

# C++ library + experiment executables (mainRVGConfigRun, mainWeights, mainDrawMap, debug mains)
RUN cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DPYTHON_EXECUTABLE=/usr/bin/python3 \
    && cmake --build build -j${JOBS} --target mainRVGConfigRun mainWeights mainDrawMap

# Python bindings (same as `pip install .`, but with capped parallelism)
RUN cmake -S . -B build-py -DCMAKE_BUILD_TYPE=Release -DPYTHON_EXECUTABLE=/usr/bin/python3 \
        -DPYTHON_BINDINGS=ON -DVISIBILITY_QUERY=TEV \
    && cmake --build build-py -j${JOBS} --target rvg \
    && mkdir -p /rvg/pylib && cp build-py/rvg*.so build-py/libRotationalVisibilityGraph.so /rvg/pylib/ \
    && cp rvg.pyi py.typed /rvg/pylib/
ENV PYTHONPATH=/rvg/pylib LD_LIBRARY_PATH=/rvg/pylib

COPY docker /rvg/docker
RUN chmod +x /rvg/docker/*.sh
CMD ["/rvg/docker/run_demo.sh"]

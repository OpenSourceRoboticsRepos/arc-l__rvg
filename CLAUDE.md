# CLAUDE.md

## What this is
RVG (Rotation-stacked Visibility Graph), ICRA 2025: "Asymptotically-Optimal Multi-Query Path
Planning for a Polygonal Robot" (Zhang, Ye, Yu). A multi-query SE(2) planner for a (possibly
non-convex) polygonal robot among polygonal obstacles: the rotation range is discretized into
`resolution` layers; in each layer the obstacles are grown by the Minkowski sum of the robot swept
over that rotation interval (CGAL), a visibility graph is built per layer, layers are stacked and
connected, and Dijkstra/A* finds the path with cost `w_e * translation + w_r * rotation`.
C++17 library with pybind11 bindings; no ROS, no GPU, no learning.

## Layout
- `VisibilityGraph/` core: `Vertex`, `Edge`, `Polygon` (CGAL wrappers, Minkowski sums), `Layer`
  (one rotation slice), `VisibilityGraph` (stacking, search, drawing), `MapGenerator`.
- `Utils/` timing, printing, `Pragma.h` (CGAL typedef macros, matplotlib script snippets).
- `Python/` pybind11 bindings (module `rvg`: `vertex`, `polygon`, `rvg`, `get_robot`, ...).
- `Main/Experiments/` executables, e.g. `mainRVGConfigRun <cfg.xml> <resolution> <threads> [fig.gif]`.
- `Main/VisibilityGraphDebug/` many small debug mains. `OMPL/` + `Main/OMPLDebug` comparison vs
  OMPL (optional, `-DOMPL_ENABLE=ON`).
- `Configs/*.xml` environments (robot, boundary, obstacles, start/goal). `scripts/` benchmark plots.
- `extern/` git submodules CGAL (5.6.x), pybind11, ompl, tracy (empty unless `--recurse-submodules`).

## Build
Deps: boost, gmp, mpfr, tinyxml2, eigen3, python3 + numpy/matplotlib. CGAL is configured and
installed (header-only) from `extern/CGAL` at CMake configure time (`cmake/FindCGAL.cmake`).
```
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DPYTHON_EXECUTABLE=$(which python3)
cmake --build build -j3 --target mainRVGConfigRun
# Python bindings: pip install .   (or cmake ... -DPYTHON_BINDINGS=ON --target rvg)
```
Plots are produced by writing a matplotlib script and running `PYTHON_EXECUTABLE` on it.
CMake adds `-march=native`.

## Run
`./build/mainRVGConfigRun Configs/EasyDemo.xml 36 3` prints build/search time and path length.
Python: see `python-example/rvg_basic_usage.py`, `pacman.py`.

## Docker (replication)
- `Dockerfile` (Ubuntu 22.04): installs deps, fetches CGAL/pybind11 submodules at the pinned
  commits, builds `mainRVGConfigRun`, `mainWeights`, `mainDrawMap` and the `rvg` Python module.
- `docker/run_demo.sh` (default CMD): runs `mainRVGConfigRun` on `EasyDemo`, `HardDemo`, `env3`,
  draws the EasyDemo solution, then `docker/demo_python.py` (README example + pacman.xml multi-query).
  Prints `[demo] RESULT: PASS|FAIL`.
```
docker build --progress=plain -t osrr/arc-l__rvg:demo .
docker run --rm --name osrr_rvg -v $PWD/out:/out osrr/arc-l__rvg:demo
```
Env: `RVG_THREADS` (3), `RVG_RES` (36), `RVG_CONFIGS`.

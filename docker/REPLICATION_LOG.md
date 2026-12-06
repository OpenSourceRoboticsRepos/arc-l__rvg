---
venue: ICRA
year: 2025
repo: arc-l__rvg
url: https://github.com/arc-l/rvg
commit: ce1118b
paper: Asymptotically-Optimal Multi-Query Path Planning for a Polygonal Robot
languages: C++, Python
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, docker/run_demo.sh, docker/demo_python.py
base_image: ubuntu:22.04
gpu_required: "no"
data: bundled (Configs/*.xml environments)
demo: C++ mainRVGConfigRun on EasyDemo/HardDemo/env3 (res 36, 3 threads) + solution drawing; Python bindings on README example and pacman.xml (forward + reverse multi-query)
run_command: docker build --progress=plain -t osrr/arc-l__rvg:demo . && docker run --rm --name osrr_rvg -v $PWD/out:/out osrr/arc-l__rvg:demo
result: partial
result_detail: "RVG paths found: EasyDemo 37.424 (build 0.25 s), HardDemo 36.254 (build 4.0 s), env3 109.441; Python README example 10.168, pacman 15.172 fwd = 15.172 reverse query; drawn PNG/GIF correct; [demo] RESULT: PASS"
fixes: empty git submodules fetched at pinned commits (CGAL 9911b4e, pybind11 b70b8eb) by shallow fetch-by-sha; Python module built with cmake -DPYTHON_BINDINGS=ON instead of pip install . to cap -j24 at -j3; MPLBACKEND=Agg for headless matplotlib drawing
image_size: 1.79 GB
build_minutes: 12
work_minutes: 25
date: "2026-12-06"
---

## Summary
RVG (rotation-stacked visibility graph) builds and runs in an Ubuntu 22.04 container on CPU. No GPU is needed. The
container builds the C++ library and experiment executables and the pybind11 `rvg` Python module.
The default `docker run` plans paths on three bundled environments with the paper's
`mainRVGConfigRun` executable and draws one solution (PNG + GIF animation). It then runs the README's
Python API example and a multi-query on `Configs/pacman.xml` (non-convex robot).
Every query returned a collision-free path with the correct endpoints, and the run ends with `[demo] RESULT: PASS`.

## Repository
- C++17 library (`VisibilityGraph/`, `Utils/`) built on CGAL (Minkowski sums, polygon ops), Boost,
  GMP/MPFR, TinyXML2 and Eigen. It has OpenMP parallelism over layers.
- `Python/` pybind11 bindings; `setup.py` (CMake extension); `rvg.pyi` stubs.
- `Main/Experiments/` holds the paper's experiment mains (config run, weights, OMPL comparisons). The OMPL
  comparisons need `-DOMPL_ENABLE=ON` and an OMPL install, and were not built.
- `Configs/` has about 50 XML environments (EasyDemo, HardDemo, env1-8, fixed/random benchmark maps).
- The submodules `extern/{CGAL,pybind11,ompl,tracy}` are empty in the provided checkout.
- Drawing works by writing a matplotlib script and running it with the `PYTHON_EXECUTABLE` set at compile time.

## Steps
1. I read the README, CMakeLists.txt, `cmake/LoadLibs.cmake`, `cmake/FindCGAL.cmake` and setup.py. CGAL is configured
   and installed (header-only) from `extern/CGAL` during the CMake configure step, so the submodule is required.
   `git submodule status` showed all four submodules uninitialised.
2. I wrote a Dockerfile on ubuntu:22.04 with the apt deps from the README plus python3-dev, numpy, matplotlib and PIL.
   It shallow-fetches CGAL and pybind11 at the exact SHAs pinned by the superproject. The CGAL fetch took
   345 s, the slowest step.
3. C++ build: `cmake --build build -j3 --target mainRVGConfigRun mainWeights mainDrawMap` (74 s). It produced only
   warnings (`-Wreturn-type` in Edge.cpp:79, `-Wreorder`).
4. Python bindings: `pip install .` would hard-code `-j 24`, so I built them with the same CMake flags that
   setup.py uses (`-DPYTHON_BINDINGS=ON -DVISIBILITY_QUERY=TEV`), target `rvg`, at -j3 (63 s). I copied `rvg*.so`
   and `libRotationalVisibilityGraph.so` to `/rvg/pylib`, which is on PYTHONPATH and LD_LIBRARY_PATH.
5. The first build failed at the final `chmod docker/*.sh` because the build context had been captured before
   I wrote the scripts. The rebuild was fully cached for the compile layers.
6. I ran the demo. All runs passed on the first try. I checked the EasyDemo PNG visually: the robot footprint
   sweeps from the top-left to the bottom-right through the gaps between the obstacles and rotates near the corners.

## Result
Host load during the run: load average about 8-10 on 16 cores, with other replications running in parallel. Total demo time was 47 s.
```
=== [demo] mainRVGConfigRun Configs/EasyDemo.xml resolution=36 threads=3 ===
RVG BuildTime(s):  0.246
RVG SearchTime(s): 0.049
RVG Path Length:   37.424
=== [demo] mainRVGConfigRun Configs/HardDemo.xml resolution=36 threads=3 ===
RVG BuildTime(s):  4.005
RVG SearchTime(s): 0.364
RVG Path Length:   36.254
=== [demo] mainRVGConfigRun Configs/env3.xml resolution=36 threads=3 ===
RVG BuildTime(s):  0.799
RVG SearchTime(s): 0.034
RVG Path Length:   109.441
=== [demo] drawing EasyDemo solution ===
/out/EasyDemo.gif (5.4 MB), /out/EasyDemo.png
=== [demo] Python bindings ===
[py] basic: waypoints=115 length=10.168 rotation=3.491 build=0.009s search=0.0007s -> OK
[py] pacman: waypoints=250 length=15.172 rotation=12.659 build=0.194s search=0.0123s -> OK
[py] pacman reverse query: waypoints=117 length=15.172 search=0.0108s -> OK
[py] RESULT: PASS
[demo] RESULT: PASS
```

## How to reproduce
```
git clone --recurse-submodules -b osrr-replication https://github.com/OpenSourceRoboticsRepos/arc-l__rvg.git
cd arc-l__rvg
docker build --progress=plain -t osrr/arc-l__rvg:demo .
docker run --rm --name osrr_rvg -v $PWD/out:/out osrr/arc-l__rvg:demo
# options: -e RVG_THREADS=8 -e RVG_RES=72 -e RVG_CONFIGS="EasyDemo HardDemo env1 env3"
```
Outputs: `out/rvg_<cfg>.txt` (full verbose logs), `out/EasyDemo.png/.gif`, `out/py_basic.png`, `out/py_pacman.png`.

## Limitations / notes
- The OMPL comparison experiments (RRT*, BIT*, etc. against RVG, used for the paper's comparison plots) were not built.
  They need `-DOMPL_ENABLE=ON` and a separate OMPL install. The paper's timing tables (24 threads) were not reproduced.
  The demo uses 3 threads on a loaded host.
- Upstream CMake adds `-march=native`, so the image is tuned for the build host's CPU and may fail with an illegal
  instruction on a different CPU.
- The Times New Roman font is missing, so matplotlib falls back to DejaVu Sans and prints warnings.
- The GPU was down on the host during this run. It is not needed: the method is CPU-only.
- Reviewer note (result changed from success to partial): RVG builds and answers multi-query path-planning requests on the bundled environments, and the paths are drawn correctly. The paper's main claim, however, is comparative: better path cost and much lower multi-query time than sampling-based planners (OMPL RRT*, BIT*, etc.). The OMPL comparison was not built or run, and the paper's timing tables were not reproduced, so that claim was not checked.

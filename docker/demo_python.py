"""Headless demo of the RVG Python bindings (adapted from python-example/ and pacman.py).

1. The README's two-box example: rectangle robot from (-5,0) to (5,0) between two obstacles.
2. The bundled Configs/pacman.xml (non-convex 'pacman' robot), multi-query on one graph.
Checks that a path is returned whose endpoints match start/goal.
"""
import math, os, sys
import numpy as np
from rvg import vertex, polygon, rvg
import rvg as R

out = sys.argv[1] if len(sys.argv) > 1 else "/tmp"
threads = int(os.environ.get("RVG_THREADS", "3"))
ok = True

def endpoints_ok(path, s, g, tol=1e-6):
    p0, p1 = path[0], path[-1]
    return (abs(p0.getX() - s.getX()) < tol and abs(p0.getY() - s.getY()) < tol and
            abs(p1.getX() - g.getX()) < tol and abs(p1.getY() - g.getY()) < tol)

# --- 1. basic usage example ---------------------------------------------------
upper = polygon([vertex(0, 0), vertex(2, 0), vertex(2, 2), vertex(0, 2)])
lower = polygon([vertex(0, -3.5), vertex(2, -3.5), vertex(2, -1.5), vertex(0, -1.5)])
border = polygon([vertex(-10, -10), vertex(10, -10), vertex(10, 10), vertex(-10, 10)], False)
robot = polygon([vertex(0, 0), vertex(1, 0), vertex(1, 2), vertex(0, 2)], False)
start = vertex(-5, 0, 0, 2 * np.pi, 0)
goal = vertex(5, 0, 0, 2 * np.pi, 0)
vg = rvg(robot=robot, border=border, obstacles=[upper, lower], resolution=18,
         numThreads=threads, verbose=False, fineApprox=True)
vg.setWeight(euclideanWeight=1.0, rotationalWeight=0.1)
path = vg.shortestPath(start, goal, 10, False)
L = vg.getPathLength()
good = len(path) > 1 and endpoints_ok(path, start, goal) and math.isfinite(L) and L >= 10.0
print(f"[py] basic: waypoints={len(path)} length={L:.3f} rotation={vg.getTotalRotation():.3f} "
      f"build={vg.getBuildTime():.3f}s search={vg.getSearchTime():.4f}s -> {'OK' if good else 'BAD'}")
vg.draw(os.path.join(out, "py_basic.png"), True, True, False, False)
ok &= good

# --- 2. pacman.xml, multi-query ----------------------------------------------
cfg = "/rvg/Configs/pacman.xml"
robot = R.get_robot(cfg); boundary = R.get_boundary(cfg); obstacles = R.get_obstacles(cfg)
start = R.get_start(cfg); goal = R.get_goal(cfg)
vg = R.rvg(robot=robot, border=boundary, obstacles=obstacles, resolution=36,
           numThreads=threads, verbose=False, fineApprox=True)
vg.setWeight(euclideanWeight=1.0, rotationalWeight=0.1)
path = vg.shortestPath(start=start, goal=goal, interpolationDensity=10, unwrap=True)
L = vg.getPathLength()
good = len(path) > 1 and endpoints_ok(path, start, goal) and math.isfinite(L) and L > 0
print(f"[py] pacman: start={start} goal={goal}")
print(f"[py] pacman: waypoints={len(path)} length={L:.3f} rotation={vg.getTotalRotation():.3f} "
      f"build={vg.getBuildTime():.3f}s search={vg.getSearchTime():.4f}s -> {'OK' if good else 'BAD'}")
vg.draw(os.path.join(out, "py_pacman.png"), True, True, False, False)
ok &= good
# second query on the same graph (multi-query): reversed direction
path2 = vg.shortestPath(start=goal, goal=start, interpolationDensity=0, unwrap=False)
L2 = vg.getPathLength()
good = len(path2) > 1 and abs(L2 - L) / L < 0.05
print(f"[py] pacman reverse query: waypoints={len(path2)} length={L2:.3f} search={vg.getSearchTime():.4f}s "
      f"-> {'OK' if good else 'BAD'}")
ok &= good
print("[py] RESULT:", "PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)

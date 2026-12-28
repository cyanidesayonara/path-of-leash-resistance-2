"""Plans a walk through a barri's streets (backlog 61, docs/specs/missions.md,
Third walks): from spawn through the given targets, each leg the shortest
grid path that keeps a human clear of blocks, props and barriers for both
co-op pairs, cut down to the few corners whose straight legs stay clear.
Prints the corners and how much of the walk is new ground (over 8 m from
the first walk), for a generator's FAR_WALK; the layout audit checks them
again.

  python tools/plan_walk.py <layout> x,z [x,z ...]
"""

import heapq
import json
import math
import sys
REG = json.load(open('data/registry.json'))
KINDS = REG.get('kinds', REG)
KINDS = KINDS if isinstance(KINDS, dict) else {k['id']: k for k in KINDS}
CLEAR = 1.4   # human radius 0.3 + room
SHIFT = 1.5   # second pair walks 1.5 m east

def load(name):
    d = json.load(open(f'data/layouts/{name}.json'))
    b = d['manifest']['worldBounds']; dd = d['districts'][0]
    return b, dd

def blocked_fn(b, dd):
    rects = [(p['x0'], p['z0'], p['x1'], p['z1']) for p in dd['parcels']]
    circles = []
    for p in dd['props']:
        k = KINDS.get(p['kind'], {})
        if k.get('loose'):
            continue
        if 'radius' in k:
            r = k['radius']
        elif 'size' in k:
            sx, _, sz = k['size']; r = math.hypot(sx, sz) / 2
        else:
            r = 0.5
        circles.append((p['x'], p['z'], r))
    segs = []
    for bar in dd.get('barriers', []):
        if KINDS.get(bar['kind'], {}).get('body') == 'walk_through':
            continue  # a bridge overhead, a flower border
        pts = bar['points']
        segs += [(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
    def seg_d(x, z, a, c):
        dx, dz = c[0]-a[0], c[1]-a[1]; L = dx*dx + dz*dz
        t = 0 if L == 0 else max(0, min(1, ((x-a[0])*dx + (z-a[1])*dz) / L))
        return math.hypot(x-a[0]-t*dx, z-a[1]-t*dz)
    def one(x, z):
        for a, c in segs:
            if seg_d(x, z, a, c) < CLEAR + 0.2:
                return True
        if x < b['x0'] + 3 or x > b['x1'] - 3 or z < b['z0'] + 3 or z > b['z1'] - 3:
            return True
        for x0, z0, x1, z1 in rects:
            if x0 - CLEAR < x < x1 + CLEAR and z0 - CLEAR < z < z1 + CLEAR:
                return True
        for cx, cz, r in circles:
            if math.hypot(x - cx, z - cz) < r + CLEAR:
                return True
        return False
    return lambda x, z: one(x, z) or one(x + SHIFT, z)

def astar(bl, a, g):
    a = (round(a[0]), round(a[1])); g = (round(g[0]), round(g[1]))
    openq = [(0, a)]; came = {a: None}; cost = {a: 0}
    while openq:
        _, c = heapq.heappop(openq)
        if c == g: break
        for dx, dz in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            n = (c[0] + dx, c[1] + dz)
            if bl(*n) and n != g: continue
            nc = cost[c] + math.hypot(dx, dz)
            if nc < cost.get(n, 1e18):
                cost[n] = nc; came[n] = c
                heapq.heappush(openq, (nc + math.hypot(g[0]-n[0], g[1]-n[1]), n))
    if g not in came: return None
    out = []; c = g
    while c: out.append(c); c = came[c]
    return out[::-1]

def clear_line(bl, a, b):
    n = max(1, int(math.hypot(b[0]-a[0], b[1]-a[1]) / 0.4))
    return all(not bl(a[0] + (b[0]-a[0]) * k / n, a[1] + (b[1]-a[1]) * k / n) for k in range(n + 1))

def simplify(bl, path):
    out = [path[0]]; i = 0
    while i < len(path) - 1:
        j = len(path) - 1
        while j > i + 1 and not clear_line(bl, path[i], path[j]): j -= 1
        out.append(path[j]); i = j
    return out

def plan(name, targets):
    b, dd = load(name); bl = blocked_fn(b, dd)
    A = {a['id']: a for a in dd['anchors']}
    start = (A['spawn_human']['x'], A['spawn_human']['z'])
    corners = [start]; cur = start
    for t in targets:
        if bl(*t): print('  target blocked', t)
        p = astar(bl, cur, t)
        if p is None: print('  no path to', t); return None
        corners += simplify(bl, p)[1:]; cur = t
    old = [start] + [(A[f'route_{i}']['x'], A[f'route_{i}']['z']) for i in range(40) if f'route_{i}' in A]
    def dseg(p, a, c):
        dx, dz = c[0]-a[0], c[1]-a[1]; L = dx*dx + dz*dz
        t = 0 if L == 0 else max(0, min(1, ((p[0]-a[0])*dx + (p[1]-a[1])*dz) / L))
        return math.hypot(p[0]-a[0]-t*dx, p[1]-a[1]-t*dz)
    new = 0; tot = 0
    for a, c in zip(corners, corners[1:]):
        n = max(1, int(math.hypot(c[0]-a[0], c[1]-a[1])))
        for k in range(n):
            p = (a[0] + (c[0]-a[0]) * k / n, a[1] + (c[1]-a[1]) * k / n)
            tot += 1
            if min(dseg(p, x, y) for x, y in zip(old, old[1:])) > 8: new += 1
    print(f'{name}: {len(corners)-1} corners, {tot} m, {100*new//max(1,tot)}% new: {corners[1:]}')
    return corners[1:]

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    targets = [tuple(float(v) for v in t.split(',')) for t in sys.argv[2:]]
    plan(sys.argv[1], [(round(x), round(z)) for x, z in targets])

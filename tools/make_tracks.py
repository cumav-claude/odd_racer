#!/usr/bin/env python3
"""Writes tracks/*.tscn from the layouts below. Only needed to start over:
the scenes are normal Godot scenes, so you can edit the Road path and landmarks by hand."""
import math, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
D = "res://crew_decor/"
HW = 11.0

def col(h):
    return "Color(%s, 1)" % ", ".join("%.4f" % (int(h[i:i+2], 16) / 255) for i in (0, 2, 4))

TRACKS = {
 "sock_meadow": dict(
  title="Sock Meadow", tagline="Smells like Sunday laundry", scale=1.2, music="music_meadow",
  pts=[(0,0,0),(90,0,0),(170,-10,2),(225,-60,6),(215,-130,10),(150,-165,10),(95,-130,6),(40,-95,3),(-20,-130,2),(-60,-200,6),(-135,-215,10),(-190,-160,6),(-182,-95,2),(-190,-38,0),(-135,0,0),(-60,0,0)],
  colors=dict(sky_top="ff9f45", sky_low="ffe07a", cloud="fff3c9", ground_a="7fd1a8", ground_b="6cc29a", road="5b4b8a", kerb_a="e8394a", kerb_b="fff6df"),
  hills=9, meadow=2600, forest_n=150, small_n=110, grip=1.0,
  forest="plants/beanie_tree plants/beanie_tree_red plants/lollipop_tree plants/lollipop_tree_blue plants/sock_tree plants/sock_tree plants/lollipop_tree_mint plants/fried_egg_flower",
  small="ground/mushroom_gang ground/peeking_bush ground/sleepy_rock_moss ground/flower_patch ground/onion_patch ground/pebbles",
  items=[.13,.40,.63,.86], pads=[(.205,0),(.47,-5),(.705,4)], ramps=[(.925,0)], tunnels=[.085], snails=[.55], puddles=[], lob=None,
  marks=[("crying_hill",.33,-62,1.3),("sneaker_house",.16,34,1.4),("sneaker_house_mint",.6,38,1.3),("sneaker_house_red",.78,-38,1.3),("tear_pond",.45,34,1.5),("burping_volcano",.25,75,1.6),
         ("sneaker_snail",.72,26,1.5)],
  sky=[("beanie_balloon",.2,-45,24,1.4),("beanie_balloon_pink",.52,45,30,1.5),("beanie_balloon_red",.9,50,26,1.3),("floating_island",.68,70,42,1.5),("crying_cloud",.35,40,26,2)],
  sun=(150,95,330,1.0)),
 "meltdown_volcano": dict(
  title="Meltdown Volcano", tagline="It is not angry. It is just burping", scale=1.2, music="music_volcano",
  pts=[(0,0,0),(80,0,0),(150,20,4),(200,75,10),(185,145,18),(115,165,22),(60,120,18),(0,100,12),(-50,140,10),(-60,210,8),(-130,240,4),(-195,195,2),(-175,125,0),(-205,60,0),(-150,5,0),(-75,0,0)],
  colors=dict(sky_top="4a2a7d", sky_low="ff7a6b", cloud="ff9f8a", ground_a="e79a5c", ground_b="d9864f", road="43345f", kerb_a="ffcf4d", kerb_b="3a2a55"),
  hills=16, meadow=500, forest_n=130, small_n=110, grip=1.0,
  forest="plants/boxing_cactus plants/boxing_cactus plants/boxing_cactus_purple plants/sock_tree_autumn plants/beanie_tree_gold plants/snail_shell_tree",
  small="ground/sleepy_rock ground/sleepy_rock ground/pebbles ground/mushroom_gang ground/onion_patch ground/peeking_bush_pink",
  items=[.12,.36,.60,.84], pads=[(.18,0),(.42,5),(.66,-4),(.93,0)], ramps=[(.40,-4),(.955,0)], tunnels=[.08], snails=[], puddles=[], lob=(.24,.56),
  marks=[("burping_volcano",.42,85,2.1),("burping_volcano",.13,-80,1.6),("sneaker_house_red",.72,-36,1.4),("tear_pond",.76,38,1.4),("sneaker_snail",.88,28,1.8),("burping_volcano",.66,70,1.5)],
  sky=[("beanie_balloon_red",.2,-45,28,1.4),("floating_island",.55,-70,40,1.6),("floating_island",.92,75,44,1.3),("crying_cloud",.7,30,24,2)],
  sun=(-190,70,360,1.0)),
 "brain_freeze": dict(
  title="Brain Freeze Peak", tagline="Hold on to your beanie", scale=1.15, music="music_ice",
  pts=[(0,0,0),(100,0,0),(190,-5,0),(250,45,4),(235,120,10),(165,140,14),(100,95,14),(40,110,10),(20,180,8),(80,235,12),(60,300,16),(-20,310,18),(-95,270,14),(-90,195,8),(-150,150,6),(-215,95,3),(-190,20,0),(-100,0,0)],
  colors=dict(sky_top="4f8fe0", sky_low="ffd3e6", cloud="ffffff", ground_a="eaf4ff", ground_b="d3e6fb", road="6f86c9", kerb_a="ff6fa3", kerb_b="ffffff"),
  hills=20, meadow=250, forest_n=170, small_n=80, grip=0.62,
  forest="plants/cloud_pine plants/cloud_pine plants/cloud_pine plants/lollipop_tree_blue plants/lollipop_tree_mint plants/beanie_tree",
  small="ground/sleepy_rock ground/mushroom_gang_blue ground/pebbles ground/peeking_bush_pink",
  items=[.11,.33,.58,.82], pads=[(.17,0),(.38,-5),(.62,5),(.90,0)], ramps=[(.50,0),(.94,3)], tunnels=[.05], snails=[.71,.735], puddles=[], lob=(.40,.66),
  marks=[("burping_volcano_ice",.30,80,2.6),("crying_hill",.57,68,1.4),("sneaker_house_mint",.2,-36,1.4),("sneaker_house",.86,38,1.4),("tear_pond",.45,-40,1.6),("burping_volcano_ice",.8,-80,1.8)],
  sky=[("beanie_balloon",.15,45,26,1.4),("beanie_balloon_pink",.65,-50,30,1.5),("floating_island",.35,-75,40,1.6),("crying_cloud",.52,40,30,2.2),("crying_cloud",.75,40,26,2)],
  sun=(230,80,-330,1.0)),
}

def catmull(p):
    n = len(p); segs = []
    for i in range(n):
        a, b, c = p[i-1], p[i], p[(i+1) % n]
        t = [(c[k]-a[k]) / 2 for k in range(3)]
        segs.append((b, t))
    return segs

def bez(segs, per=60):
    out = []; n = len(segs)
    for i in range(n):
        p0, t0 = segs[i]; p3, t3 = segs[(i+1) % n]
        p1 = [p0[k]+t0[k]/3 for k in range(3)]; p2 = [p3[k]-t3[k]/3 for k in range(3)]
        for j in range(per):
            u = j/per; v = 1-u
            out.append(tuple(v**3*p0[k]+3*v*v*u*p1[k]+3*v*u*u*p2[k]+u**3*p3[k] for k in range(3)))
    return out

def even(pts, step=2.0):
    cum = [0]
    for i in range(len(pts)):
        cum.append(cum[-1]+math.dist(pts[i], pts[(i+1) % len(pts)]))
    L = cum[-1]; n = round(L/step); res = []; j = 0
    for i in range(n):
        s = i*L/n
        while cum[j+1] < s: j += 1
        f = (s-cum[j])/(cum[j+1]-cum[j]); a, b = pts[j], pts[(j+1) % len(pts)]
        res.append(tuple(a[k]+(b[k]-a[k])*f for k in range(3)))
    return res, L

for name, t in TRACKS.items():
    S = t["scale"]
    segs = catmull([(x*S, y, z*S) for x, z, y in t["pts"]])
    line, L = even(bez(segs)); n = len(line)
    # --- checks
    def tang(i):
        a, b = line[i-3], line[(i+3) % n]; d = math.dist(a, b); return ((b[0]-a[0])/d, (b[1]-a[1])/d, (b[2]-a[2])/d)
    ang = [math.atan2(tang(i)[0], tang(i)[2]) for i in range(n)]
    curv = [abs((ang[(i+4) % n]-ang[i-4]+math.pi) % (2*math.pi)-math.pi)/(8*L/n) for i in range(n)]
    gap = min(math.hypot(line[i][0]-line[j][0], line[i][2]-line[j][2]) for i in range(0, n, 4) for j in range(0, n, 4) if min(abs(i-j), n-abs(i-j))*L/n > 130)
    print("%s length %.0f  min radius %.0f  closest gap %.0f" % (name, L, 1/max(curv), gap))
    print("  radius by t:", " ".join("%.2f:%d" % (k/40, min(999, 1/max(1e-3, max(curv[int(k/40*n):int((k+1)/40*n)])))) for k in range(40)))
    ext, body = [], []
    ids = {}
    def res(path, typ="PackedScene"):
        if path not in ids:
            ids[path] = "r%d" % (len(ids)+1)
            ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, path, ids[path]))
        return 'ExtResource("%s")' % ids[path]
    script = res("res://game/track.gd", "Script")
    arr = lambda s: "Array[PackedScene]([%s])" % ", ".join(res(D+x+".tscn") for x in s.split())
    v2 = lambda l: "PackedVector2Array(%s)" % ", ".join("%g, %g" % p for p in l)
    f1 = lambda l: "PackedFloat32Array(%s)" % ", ".join("%g" % p for p in l)
    root = ['[node name="%s" type="Node3D"]' % t["title"].replace(" ", ""), "script = "+script,
        'title = "%s"' % t["title"], 'tagline = "%s"' % t["tagline"], 'music = "%s"' % t["music"], "half_width = %g" % HW, "grip = %g" % t["grip"]]
    root += ["%s = %s" % (k, col(v)) for k, v in t["colors"].items()]
    root += ["hill_height = %g" % t["hills"], "meadow_count = %d" % t["meadow"], "forest = "+arr(t["forest"]), "forest_count = %d" % t["forest_n"],
        "small_decor = "+arr(t["small"]), "small_count = %d" % t["small_n"], "item_rows = "+f1(t["items"]), "boost_pads = "+v2(t["pads"]), "ramps = "+v2(t["ramps"]),
        "tunnels = "+f1(t["tunnels"]), "snail_crossings = "+f1(t["snails"]), "lob_zone = Vector2(%g, %g)" % (t["lob"] or (0, 0))]
    data = []
    for p, tg in segs:
        h = [x/3 for x in tg]
        data += [-h[0], -h[1], -h[2], h[0], h[1], h[2], *p]
    curve = '[sub_resource type="Curve3D" id="road"]\nclosed = true\nbake_interval = 1.0\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d\n' % (", ".join("%.3f" % x for x in data), ", ".join("0" for _ in segs), len(segs))
    body.append('[node name="Road" type="Path3D" parent="."]\ncurve = SubResource("road")\n')
    body.append('[node name="Landmarks" type="Node3D" parent="."]\n')
    def place(i, nm, x, y, z, yaw, sc):
        c, s = math.cos(yaw)*sc, math.sin(yaw)*sc
        body.append('[node name="%s%d" parent="Landmarks" instance=%s]\ntransform = Transform3D(%.4f, 0, %.4f, 0, %.4f, 0, %.4f, 0, %.4f, %.2f, %.2f, %.2f)\n' % (nm.title().replace("_", ""), i, res(D+"landmarks/"+nm+".tscn"), c, s, sc, -s, c, x, y, z))
    k = 0
    for m in [(a, b, c, 0, d) for a, b, c, d in t["marks"]]+list(t["sky"]):
        nm, tt, off, up, sc = m; k += 1
        i = int(tt*n) % n; tx, _, tz = tang(i); l = math.hypot(tx, tz)
        x = line[i][0]-tz/l*off; z = line[i][2]+tx/l*off
        near = min(math.hypot(x-q[0], z-q[2]) for q in line)
        foot = {"crying_hill": 18, "burping_volcano": 9.6, "burping_volcano_ice": 9.6, "tear_pond": 7.5, "sneaker_house": 5}.get(nm, 4)*sc
        if not up and near < foot+HW+7: print("  !! %s at %.2f: %.0f from road, needs %.0f" % (nm, tt, near, foot+HW+7))
        place(k, nm, x, up, z, math.atan2(line[i][0]-x, line[i][2]-z), sc)
    cx = sum(p[0] for p in line)/n; cz = sum(p[2] for p in line)/n; sx, sy, sz, ss = t["sun"]
    place(99, "sleepy_sun", cx+sx*1.6, sy, cz+sz*1.6, math.atan2(-sx, -sz), ss*1.3)
    with open(os.path.join(ROOT, "tracks", name+".tscn"), "w") as f:
        f.write("[gd_scene load_steps=%d format=3]\n\n%s\n\n%s\n%s\n\n%s" % (len(ext)+2, "\n".join(ext), curve, "\n".join(root), "\n".join(body)))

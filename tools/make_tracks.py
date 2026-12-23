#!/usr/bin/env python3
"""Writes tracks/*.tscn from the layouts below. Only needed to start over:
the scenes are normal Godot scenes, so you can edit the Road path and landmarks by hand."""
import json, math, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
D = "res://crew_decor/"
HW = 11.0

def col(h):
    return "Color(%s, 1)" % ", ".join("%.4f" % (int(h[i:i+2], 16) / 255) for i in (0, 2, 4))

H1, H2, H3 = "crew_decor/landmarks/sneaker_house", "crew_decor/landmarks/sneaker_house_red", "crew_decor/landmarks/sneaker_house_mint"
P, G, L, TS, SC, IT = ["crew_decor/plants/", "crew_decor/ground/", "crew_decor/landmarks/", "crew_decor/trackside/", "crew_items/scenery/", "crew_items/items/"]
# av(from, to, scenes, gap, off, size, sides, face): from/to count in points of the layout
def av(a, b, scenes, gap, off, size, sides=0, face=False): return dict(a=a, b=b, scenes=scenes, gap=gap, off=off, size=size, sides=sides, face=face)

# Everything along the lap is given as a point number of "pts": 4.5 is halfway between points 4 and 5.
TRACKS = {
 "sock_meadow": dict(
  title="Sock Meadow", tagline="Smells like Sunday laundry", music="music_meadow",
  pts=[(0,60,0),(80,60,0),(160,55,0),(235,20,2),(270,-55,5),(255,-135,10),(205,-205,18),(125,-240,25),(40,-238,26),(-40,-215,22),(-110,-175,20),(-165,-115,20),(-205,-40,18),(-265,15,14),(-335,-5,9),(-365,-75,5),(-335,-145,1),(-265,-165,0),(-190,-150,0),(-110,-125,0),(-30,-125,1),(35,-100,3),(40,-50,3),(-15,-22,2),(-85,-20,1),(-135,5,0),(-125,50,0),(-70,60,0)],
  colors=dict(sky_top="2b86e6", sky_low="bfeaff", cloud="ffffff", ground_a="8ed973", ground_b="79ca66", road="5b4b8a", kerb_a="e8394a", kerb_b="fff6df", rock_a="8f6fc0", rock_b="7b5cae", cave_a="e8394a", cave_b="fff6df", water_a="4fa8f5", water_b="d8f1ff"),
  hills=12, meadow=2600, forest_n=60, small_n=70, grip=1.0, cave_kind=0, flow=1.0,
  forest="plants/beanie_tree plants/beanie_tree_red plants/lollipop_tree plants/lollipop_tree_blue plants/sock_tree",
  small="ground/mushroom_gang ground/peeking_bush ground/sleepy_rock_moss ground/flower_patch ground/onion_patch",
  caves=[(6.9,9.0)], bridges=[(9.45,12.0)], canyons=[(15.6,17.0)], rainbow=(-0.55,-0.83), lakes=[(-105,-225,82),(-195,-85,46)], views=(9.6,3.2),
  items=[1.6,3.4,6.2,10.6,14.5,19.6,23.6], pads=[(4.4,0),(9.2,0),(16.4,-5),(24.4,4)], ramps=[(12.6,-5),(12.6,5),(20.5,0)], tunnels=[27.2], snails=[18.0], lob=None,
  avenues=[av(3.0,5.7,[H1,H2,H3],16,9,1.15,0,True), av(3.1,5.6,[TS+"eye_lamp",SC+"giant_shoebox"],16,2.5,1.2,0,True),
           av(12.9,15.3,[P+"lollipop_tree",P+"lollipop_tree_blue",P+"lollipop_tree_lemon",P+"lollipop_tree_mint"],11,1,2.6), av(13.0,15.4,[G+"mushroom_gang",G+"mushroom_gang_blue"],15,8,3.4),
           av(17.2,18.6,[P+"fried_egg_flower",SC+"daisy"],12,1,2.4), av(19.3,21.5,[P+"sock_tree",P+"beanie_tree",P+"beanie_tree_red"],10,2,1.9),
           av(22.0,25.6,[SC+"daisy",SC+"banana_palm",G+"peeking_bush_pink"],12,1,1.9), av(6.0,6.8,[P+"beanie_tree",P+"sock_tree"],10,1,2.0)],
  marks=[("burping_volcano",4.4,-95,2.4,0),("tear_pond",23.2,34,1.6,0),("sneaker_snail",14.4,44,3.5,0),("beanie_balloon",3.6,24,1.6,17),("beanie_balloon_pink",11.6,-32,2.0,20),("beanie_balloon_red",22.6,-40,1.8,16),
         ("floating_island",12.6,50,1.8,26),("floating_island",5.6,-55,1.6,38),("crying_cloud",10.4,32,2.4,30),("crying_cloud",16.4,0,2.0,26)],
  big=[("crying_hill",-175,-290,2.2,60),("crying_hill",-278,-72,1.6,85)], punch=[(16.0,1),(16.7,-1)], roll=(3.0,6.2), pins=[13.9,22.4], golds=[(8.0,0.5,-9.5),"hoop",(23.5,0.5,15)], ducks=[(-150,-205,9),(-120,-215,6),(-185,-75,7)], bunting=[3.4,3.9,4.4,4.9,5.4,24.0], sun=(150,95,330,1.0)),
 "midnight_carnival": dict(
  title="Midnight Carnival", tagline="Way past everyone's bedtime", music="music_carnival",
  pts=[(0,0,0),(85,0,0),(170,0,0),(245,-25,2),(285,-95,6),(262,-175,12),(190,-215,17),(110,-200,20),(60,-140,21),(62,-60,21),(62,20,20),(50,95,18),(-5,150,16),(-85,150,13),(-140,95,11),(-215,120,9),(-290,85,6),(-300,5,3),(-240,-40,1),(-165,-10,0),(-85,0,0)],
  colors=dict(sky_top="14103a", sky_low="8a3a9a", cloud="4a2f7a", ground_a="2f6f86", ground_b="29607a", road="2c2458", kerb_a="ff4fd0", kerb_b="6ff4ff", rock_a="6a3fa8", rock_b="54308c", cave_a="ff4fd0", cave_b="6ff4ff", water_a="3a2fb0", water_b="ff8be6", sunlight="c4c8ff"),
  hills=14, meadow=1500, forest_n=50, small_n=60, grip=1.0, cave_kind=3, flow=1.2, stars=1.0, fireworks=True, roller="coin",
  forest="plants/lollipop_tree plants/lollipop_tree_lemon plants/snail_shell_tree plants/beanie_tree_red",
  small="ground/mushroom_gang_blue ground/peeking_bush_pink ground/flower_patch ground/mushroom_gang",
  caves=[(4.6,6.5)], bridges=[(8.2,10.8)], canyons=[(15.3,16.8)], wheel=(-185,34,45,0.75), lakes=[(-62,72,46)], views=(8.8,3.0),
  items=[1.6,3.6,7.4,10.4,13.4,16.0,18.5], pads=[(2.3,0),(6.4,0),(10.1,-5),(17.6,4)], ramps=[(11.2,-5),(11.2,5),(18.9,0)], tunnels=[], snails=[], lob=None,
  punch=[(3.4,1),(4.1,-1),(15.7,1),(16.2,-1)], roll=(12.0,14.8), pins=[7.0,17.2], golds=[(5.5,0.5,9.5),"hoop",(15.0,0.5,-15)],
  avenues=[av(1.2,2.9,["crew_items/track/trophy",TS+"balloon_bunch"],14,1,2.6), av(3.0,4.5,[P+"lollipop_tree",P+"lollipop_tree_lemon",P+"lollipop_tree_blue"],11,1,2.8), av(6.7,8.0,[TS+"tube_man",TS+"loud_speaker",TS+"tube_man_blue"],12,3,1.9),
           av(11.8,14.9,[TS+"balloon_bunch",SC+"daisy",TS+"tube_man"],12,1,2.2), av(12.0,14.8,[G+"mushroom_gang",G+"mushroom_gang_blue"],17,10,3.6), av(16.9,18.8,[H1,H2,H3],17,9.5,1.3,0,True), av(16.9,18.8,[TS+"eye_lamp"],17,1,1.6,0,True)],
  marks=[("beanie_balloon",3.4,40,2.0,16),("beanie_balloon_pink",9.0,-34,2.2,26),("beanie_balloon_red",13.0,36,2.0,18),("floating_island",7.6,-60,2.2,34),("floating_island",17.4,55,1.8,34),("crying_cloud",10.0,36,2.4,44),("sneaker_snail",1.0,58,3.4,0),("burping_volcano",18.0,75,2.4,0)],
  big=[("crying_hill",190,-100,2.0,60)], ducks=[(-62,75,10),(-85,55,6)], bunting=[1.6,2.4,17.2,17.8,18.4], sun=(150,120,330,1.2)),
 "meltdown_volcano": dict(
  title="Meltdown Volcano", tagline="It is not angry. It is just burping", music="music_volcano",
  pts=[(0,110,0),(80,110,0),(160,100,0),(222,55,2),(245,-25,5),(238,-110,9),(208,-190,14),(155,-255,20),(80,-292,26),(0,-300,31),(-80,-278,36),(-135,-220,38),(-145,-145,38),(-100,-78,34),(-25,-50,28),(55,-52,20),(115,-25,12),(112,30,6),(50,48,3),(-30,34,2),(-100,18,2),(-170,15,1),(-205,60,0),(-155,107,0),(-75,111,0)],
  colors=dict(sky_top="4a2a7d", sky_low="ff7a6b", cloud="ff9f8a", ground_a="e79a5c", ground_b="d9864f", road="43345f", kerb_a="ffcf4d", kerb_b="3a2a55", rock_a="a4493f", rock_b="8a3a45", cave_a="ffb52e", cave_b="ff4a2b", water_a="ff6a2b", water_b="ffd54a"),
  hills=20, meadow=300, forest_n=60, small_n=70, grip=1.0, cave_kind=1, flow=0.6,
  forest="plants/boxing_cactus plants/boxing_cactus_purple plants/sock_tree_autumn plants/beanie_tree_gold plants/snail_shell_tree",
  small="ground/sleepy_rock ground/pebbles ground/mushroom_gang ground/onion_patch ground/peeking_bush_pink",
  caves=[(6.4,8.6)], bridges=[(9.3,12.9)], canyons=[(3.0,5.7),(17.9,19.3)], lakes=[(0,-165,88),(-200,-175,80)], views=(9.9,3.4),
  items=[1.5,3.2,5.9,9.8,14.4,18.6,22.0], pads=[(1.7,0),(8.9,0),(12.2,5),(19.6,-4)], ramps=[(13.5,-5),(13.5,5),(21.0,0)], tunnels=[24.35], snails=[], lob=(9.0,16.0),
  avenues=[av(1.2,2.9,[P+"boxing_cactus",P+"boxing_cactus_purple"],12,1,2.6), av(14.0,16.2,[P+"boxing_cactus_purple",P+"sock_tree_autumn"],13,1,2.4),
           av(16.3,17.8,[P+"beanie_tree_gold",P+"snail_shell_tree"],11,1,2.2), av(19.4,21.4,[H2,TS+"tube_man",TS+"loud_speaker"],15,10.5,1.4,0,True), av(21.6,23.2,[P+"boxing_cactus",G+"sleepy_rock"],12,1,3.0),
           av(5.8,6.3,[G+"sleepy_rock",P+"snail_shell_tree"],9,1,2.4)],
  marks=[("burping_volcano",1.5,95,2.2,0),("burping_volcano",16.6,-68,2.0,0),("sneaker_snail",1.0,46,3.2,0),("beanie_balloon_red",13.2,-34,1.8,18),("floating_island",8.8,-60,2.0,36),("floating_island",12.4,55,1.7,52),
         ("floating_island",18.2,45,1.6,36),("crying_cloud",10.6,26,2.4,54)],
  big=[("burping_volcano",0,-165,4.6,-60),("burping_volcano",-190,-75,3.9,158)], punch=[(3.4,-1),(4.3,1),(5.2,-1),(18.6,1)], roll=(17.6,20.8), pins=[1.3,15.3], golds=[(4.7,0.5,15),"hoop",(20.4,0.5,-15)], ducks=[(-185,-130,9)], bunting=[19.8,20.6,21.2], sun=(-190,70,360,1.0)),
 "brain_freeze": dict(
  title="Brain Freeze Peak", tagline="Hold on to your beanie", music="music_ice",
  pts=[(0,100,0),(90,100,0),(175,85,0),(235,30,4),(230,-45,9),(170,-92,14),(90,-98,17),(10,-110,21),(-70,-132,26),(-130,-185,32),(-120,-260,38),(-50,-300,42),(30,-285,43),(92,-235,39),(115,-165,34),(112,-90,32),(92,-22,25),(38,15,17),(-35,15,11),(-100,-18,8),(-165,-48,6),(-228,-25,3),(-238,40,0),(-180,92,0),(-95,100,0)],
  colors=dict(sky_top="3f8fe8", sky_low="d4f0ff", cloud="ffffff", ground_a="eaf4ff", ground_b="d3e6fb", road="6f86c9", kerb_a="ff6fa3", kerb_b="ffffff", rock_a="86a4e6", rock_b="6f8ad6", cave_a="59b9ff", cave_b="a98bff", water_a="8fdcff", water_b="ffffff"),
  hills=24, meadow=150, forest_n=90, small_n=50, grip=0.62, cave_kind=2, flow=0.12,
  forest="plants/cloud_pine plants/cloud_pine plants/lollipop_tree_blue plants/lollipop_tree_mint plants/beanie_tree",
  small="ground/sleepy_rock ground/mushroom_gang_blue ground/pebbles ground/peeking_bush_pink",
  caves=[(6.5,8.5)], bridges=[(13.9,16.3)], canyons=[(9.6,11.4)], lakes=[(125,-38,52),(-150,30,40)], views=(14.6,8.9),
  items=[1.5,3.4,5.7,9.3,12.2,16.8,20.4], pads=[(3.6,0),(8.8,0),(13.4,-5),(18.8,5)], ramps=[(12.8,-5),(12.8,5),(21.6,0)], tunnels=[24.3], snails=[19.2,19.6], lob=(9.2,12.6),
  avenues=[av(1.3,2.9,[P+"lollipop_tree_mint",P+"lollipop_tree_blue"],11,1,2.5), av(3.0,6.2,[P+"cloud_pine"],8,1,2.2), av(3.2,6.0,[P+"cloud_pine",P+"beanie_tree"],11,11,2.8), av(8.7,9.5,[P+"cloud_pine"],8,1,2.0),
           av(17.0,18.9,[SC+"sleepy_beanie_hill",G+"mushroom_gang_blue"],20,7,1.7), av(17.2,20.9,[P+"cloud_pine",P+"lollipop_tree_mint"],10,1,1.9), av(21.0,23.4,[H3,H1],17,9.5,1.2,0,True)],
  marks=[("burping_volcano_ice",3.6,80,2.4,0),("sneaker_snail",1.0,46,3.2,0),("beanie_balloon",12.4,34,2.0,16),("beanie_balloon_pink",15.0,30,1.8,34),("floating_island",9.0,55,2.0,38),
         ("floating_island",13.4,48,1.7,34),("crying_cloud",15.6,-34,2.6,40),("crying_cloud",6.0,30,2.2,34)],
  big=[("burping_volcano_ice",-45,-215,3.4,-60),("crying_hill",200,-185,1.9,-80)], punch=[(10.0,1),(11.0,-1)], roll=(3.0,6.2), pins=[1.2,17.6], golds=[(7.5,0.5,9.5),"hoop",(19.0,0.5,15)], ducks=[(150,-20,8),(-150,32,8)], bunting=[21.3,22.0,22.8], sun=(230,80,-330,1.0)),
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
    segs = catmull([(x, y*1.45, z) for x, z, y in t["pts"]])
    dense = bez(segs); line, L = even(dense); n = len(line)
    cum = [0]
    for i in range(len(dense)): cum.append(cum[-1]+math.dist(dense[i], dense[(i+1) % len(dense)]))
    def T(p): i = int(p*60) % len(dense); return cum[i]/L     # point number -> fraction of the lap
    # --- checks
    def tang(i):
        a, b = line[i-3], line[(i+3) % n]; d = math.dist(a, b); return ((b[0]-a[0])/d, (b[1]-a[1])/d, (b[2]-a[2])/d)
    ang = [math.atan2(tang(i)[0], tang(i)[2]) for i in range(n)]
    curv = [abs((ang[(i+4) % n]-ang[i-4]+math.pi) % (2*math.pi)-math.pi)/(8*L/n) for i in range(n)]
    gap = min(math.hypot(line[i][0]-line[j][0], line[i][2]-line[j][2]) for i in range(0, n, 4) for j in range(0, n, 4) if min(abs(i-j), n-abs(i-j))*L/n > 130)
    slope = max(abs(line[(i+3) % n][1]-line[i-3][1])/(6*L/n) for i in range(n))
    print("%s length %.0f  min radius %.0f  closest gap %.0f  steepest %.2f" % (name, L, 1/max(curv), gap, slope))
    print("  radius by point:", " ".join("%d:%d" % (k, min(999, 1/max(1e-3, max(curv[int(T(k)*n):int(T(k+.98)*n)] or [0])))) for k in range(len(segs))))
    0 and print("  radius by t:", " ".join("%.2f:%d" % (k/40, min(999, 1/max(1e-3, max(curv[int(k/40*n):int((k+1)/40*n)])))) for k in range(40)))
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
        "small_decor = "+arr(t["small"]), "small_count = %d" % t["small_n"], "item_rows = "+f1([T(x) for x in t["items"]]), "boost_pads = "+v2([(T(a), b) for a, b in t["pads"]]), "ramps = "+v2([(T(a), b) for a, b in t["ramps"]]),
        "tunnels = "+f1([T(x) for x in t["tunnels"]]), "snail_crossings = "+f1([T(x) for x in t["snails"]]), "lob_zone = Vector2(%g, %g)" % tuple(T(x) for x in (t["lob"] or (0, 0)))]
    rng = lambda l: v2([(T(a), T(b)) for a, b in l])
    root += ["caves = "+rng(t["caves"]), "cave_kind = %d" % t["cave_kind"], "bridges = "+rng(t["bridges"]), "canyons = "+rng(t["canyons"]), "water_flow = %g" % t["flow"],
        "lakes = PackedVector3Array(%s)" % ", ".join("%g, %g, %g" % (x, r, z) for x, z, r in t["lakes"]), "punchers = "+v2([(T(a), b) for a, b in t["punch"]]), "roll_zone = Vector2(%g, %g)" % tuple(T(x) for x in t["roll"]), "roller = \"%s\"" % t.get("roller", "snow" if t["cave_kind"] == 2 else "onion"),
        "pins = "+f1([T(x) for x in t["pins"]]), "golds = PackedVector3Array(%s)" % ", ".join("%g, %g, %g" % ((T(t["ramps"][1][0])+32/L, 4.2, t["ramps"][1][1]) if q == "hoop" else (T(q[0]), q[1], q[2])) for q in t["golds"]), "stars = %g" % t.get("stars", 0), "weather = \"%s\"" % ["petals", "embers", "snow", "confetti"][t["cave_kind"]], "glow = %g" % {1: 0.5, 3: 0.55}.get(t["cave_kind"], 0), "ray_color = "+col(["ffffff", "ffc27a", "ffffff", "ff8be6"][t["cave_kind"]]),
        "far_hills = "+col(["5f9fd8", "7a2f5a", "7f9fe0", "3a1f6a"][t["cave_kind"]]), "rainbow = Vector2(%g, %g)" % t.get("rainbow", (0, 0)), "big_wheel = Vector4(%g, %g, %g, %g)" % t.get("wheel", (0, 0, 0, 0)),
        "fireworks = %s" % str(t.get("fireworks", False)).lower(),
        "views = Vector2(%g, %g)" % tuple(T(x) for x in t["views"]),
        "buntings = "+f1([T(x) for x in t["bunting"]]),
        "avenues = Array[Dictionary]([%s])" % ", ".join("{%s}" % ", ".join('"%s": %s' % (k, json.dumps(v)) for k, v in dict({"from": T(q["a"]), "to": T(q["b"])}, **{k: v for k, v in q.items() if k not in "ab"}).items()) for q in t["avenues"])]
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
    for m in t["marks"]:
        nm, tt, off, sc, up = m; tt = T(tt); k += 1
        i = int(tt*n) % n; tx, _, tz = tang(i); l = math.hypot(tx, tz)
        x = line[i][0]-tz/l*off; z = line[i][2]+tx/l*off
        near = min(math.hypot(x-q[0], z-q[2]) for q in line)
        foot = {"crying_hill": 18, "burping_volcano": 9.6, "burping_volcano_ice": 9.6, "tear_pond": 7.5, "sneaker_house": 5}.get(nm, 4)*sc
        if not up and near < foot+HW+7: print("  !! %s at %.2f: %.0f from road, needs %.0f" % (nm, tt, near, foot+HW+7))
        place(k, nm, x, up, z, math.atan2(line[i][0]-x, line[i][2]-z), sc)
    cx = sum(p[0] for p in line)/n; cz = sum(p[2] for p in line)/n; sx, sy, sz, ss = t["sun"]
    place(99, "sleepy_sun", cx+sx*1.6, sy, cz+sz*1.6, math.atan2(-sx, -sz), ss*1.3)
    for q, (nm, x, z, sc, yaw) in enumerate(t["big"]):
        near = min(math.hypot(x-p[0], z-p[2]) for p in line)
        if near < {"crying_hill": 18}.get(nm, 9.6)*sc+HW+5: print("  !! %s: %.0f from road" % (nm, near))
        place(50+q, nm, x, 0, z, math.radians(yaw), sc)
    for q, (x, z, sc) in enumerate(t["ducks"]):
        body.append('[node name="Duck%d" parent="Landmarks" instance=%s]\ntransform = Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g, %g, -0.6, %g)\n' % (q, res("res://crew_items/items/angry_duck.tscn"), sc, sc, sc, x, z))
    with open(os.path.join(ROOT, "tracks", name+".tscn"), "w") as f:
        f.write("[gd_scene load_steps=%d format=3]\n\n%s\n\n%s\n%s\n\n%s" % (len(ext)+2, "\n".join(ext), curve, "\n".join(root), "\n".join(body)))

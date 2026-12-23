#!/usr/bin/env python3
"""Recolours the kart paint for the three rival karts."""
import os
import numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
for k in ("bird", "monkey", "banana"):
    a = np.array(Image.open(f"{R}/crew_karts/models/{k}_kart_kart_paint.png").convert("RGB")).astype(float)/255
    l = (a @ [.3, .55, .15])[..., None]; ramp = [np.array(c)/255 for c in ((96, 48, 20), (232, 150, 20), (255, 216, 84), (255, 250, 214))]
    x = np.clip(l*3, 0, 2.999); i = x.astype(int)[..., 0]; R4 = np.array(ramp); g = R4[i]*(1-(x-i[..., None])) + R4[i+1]*(x-i[..., None])
    Image.fromarray((g*255).astype("uint8")).save(f"{R}/game/art/{k}_gold.png")
for k, shift in (("bird", 0.45), ("monkey", 0.42), ("banana", 0.24)):
    im = Image.open(f"{R}/crew_karts/models/{k}_kart_kart_paint.png").convert("HSV")
    a = np.array(im); a[..., 0] = (a[..., 0].astype(int) + int(shift*256)) % 256
    Image.fromarray(a, "HSV").convert("RGB").save(f"{R}/game/art/{k}_alt.png")

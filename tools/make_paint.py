#!/usr/bin/env python3
"""Recolours the kart paint for the three rival karts."""
import os
import numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
for k, shift in (("bird", 0.45), ("monkey", 0.42), ("banana", 0.24)):
    im = Image.open(f"{R}/crew_karts/models/{k}_kart_kart_paint.png").convert("HSV")
    a = np.array(im); a[..., 0] = (a[..., 0].astype(int) + int(shift*256)) % 256
    Image.fromarray(a, "HSV").convert("RGB").save(f"{R}/game/art/{k}_alt.png")

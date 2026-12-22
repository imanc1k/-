"""Fire-coloured versions of the blue aura textures. Usage: fire_recolor.py TEXTURE_DIR"""
import sys, cv2, numpy as np
for src, dst in (("aura_energy_flipbook_4x4", "fire_energy_flipbook_4x4"), ("aura_lightning_beam", "fire_beam"), ("aura_haze", "fire_haze"), ("aura_spark", "fire_spark"), ("aura_ring", "fire_ring"), ("fx_crack", "fire_crack")):
    a = cv2.imread(f"{sys.argv[1]}/{src}.png", -1).astype(np.float32)/255
    b, g, r = a[..., 0], a[..., 1], a[..., 2]            # blue becomes red, white cores turn golden
    cv2.imwrite(f"{sys.argv[1]}/{dst}.png", (np.dstack([r*.25, np.clip(g*.58+r*.10, 0, 1), b, a[..., 3]])*255).round().astype(np.uint8))

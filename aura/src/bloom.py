"""Adds the glow of bright light to a render, like the game does. Usage: bloom.py IN.png OUT.png [strength]"""
import sys, numpy as np
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert('RGB'); k = float(sys.argv[3]) if len(sys.argv) > 3 else 1.; a = np.asarray(im, np.float32)/255; hot = np.clip(a-.52, 0, 1)*1.6; out = a.copy(); w = im.width
for r, g in ((.004, .5), (.014, .45), (.045, .5)):
    small = Image.fromarray((np.clip(hot, 0, 1)*255).astype(np.uint8)).resize((w//4, im.height//4), 2).filter(ImageFilter.GaussianBlur(r*w/4)).resize(im.size, 2); out = 1-(1-out)*(1-np.asarray(small, np.float32)/255*g*k)
Image.fromarray((np.clip(out, 0, 1)*255).astype(np.uint8)).save(sys.argv[2])

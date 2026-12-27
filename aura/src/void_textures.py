"""The pictures of the demon's powers in violet, like the liquid in his tendrils: python3 void_textures.py PALETTE.png     (needs numpy and Pillow)
Turns the red of the fiend_*.png into violet and leaves light, shade and holes as they are; PALETTE.png is written by fiend_meshes.py, its rows 'fiend' and 'gore' are turned too -> void_skin.png"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

HOME = Path(__file__).parent.parent / 'textures'
VIOLET = np.array([.56, .14, 1.])


def violet(rgb):  # what was red gets the violet of the same strength; white and grey stay
    x = rgb.astype(np.float32) / 255; top, low = x.max(-1, keepdims=True), x.min(-1, keepdims=True); full = np.where(top > 0, (top - low) / np.maximum(top, 1e-6), 0)
    return ((top * (1 - full + full * VIOLET)).clip(0, 1) * 255).round().astype(np.uint8)


if __name__ == '__main__':
    for name in ('arm', 'print', 'thread', 'rift', 'water', 'deep', 'wood', 'ash', 'far'):
        im = Image.open(HOME / f'fiend_{name}.png'); a = np.array(im.convert('RGBA')); a[..., :3] = violet(a[..., :3])
        Image.fromarray(a if im.mode in ('RGBA', 'LA', 'P') else a[..., :3]).save(HOME / f'void_{name}.png')
    from sculpt import ORDER
    a = np.array(Image.open(sys.argv[1]).convert('RGB')); high = 256 // len(ORDER)
    for row in ('fiend', 'gore', 'flesh'):
        y = ORDER.index(row) * high; a[y:y + high] = violet(a[y:y + high])
    Image.fromarray(a).save(HOME / 'void_skin.png')

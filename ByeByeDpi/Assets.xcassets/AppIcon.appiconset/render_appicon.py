#!/usr/bin/env python3
"""Compose AppIcon-iOS-1024.png from AppIcon-logo-source.png (white logo on black).

Background: 45° gradient, light top-right → dark bottom-left (~#335FFF family, -10%).
Gloss: only on the logo glyph.
"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
SRC = HERE / "AppIcon-logo-source.png"
DST = HERE / "AppIcon-iOS-1024.png"
SIZE = 1024


def main() -> None:
    c_light = np.array([0x5A, 0x8C, 0xFF], dtype=np.float32) * 0.90
    c_mid = np.array([0x33, 0x5F, 0xFF], dtype=np.float32) * 0.90
    c_dark = np.array([0x15, 0x2A, 0xA8], dtype=np.float32) * 0.90

    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    # 45°: light top-right → dark bottom-left
    t = ((SIZE - 1 - xx) + yy) / (2.0 * (SIZE - 1))
    mid = 0.48
    w_light = np.clip((mid - t) / mid, 0, 1)
    w_dark = np.clip((t - mid) / (1 - mid), 0, 1)
    w_mid = 1.0 - w_light - w_dark
    bg = w_light[..., None] * c_light + w_mid[..., None] * c_mid + w_dark[..., None] * c_dark

    logo = np.asarray(Image.open(SRC).convert("RGB"), dtype=np.float32)
    if logo.shape[0] != SIZE or logo.shape[1] != SIZE:
        raise SystemExit(f"expected {SIZE}x{SIZE} source, got {logo.shape[1]}x{logo.shape[0]}")

    luma = 0.2126 * logo[..., 0] + 0.7152 * logo[..., 1] + 0.0722 * logo[..., 2]
    alpha = (luma / 255.0)[..., None]

    y = yy / (SIZE - 1)
    base_l = 210.0 + (1.0 - y) * 35.0
    spec = np.clip(1.0 - np.abs(y - 0.20) / 0.16, 0, 1) ** 1.3 * 45.0
    glyph_l = np.clip(base_l + spec, 0, 255)[..., None]
    glyph = np.concatenate([glyph_l, glyph_l, glyph_l], axis=-1)

    out = np.clip(bg * (1.0 - alpha) + glyph * alpha, 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGB").save(DST, "PNG")
    print(f"wrote {DST}")
    print(f"  TR {tuple(out[20, SIZE - 21])}  BL {tuple(out[SIZE - 21, 20])}")


if __name__ == "__main__":
    main()

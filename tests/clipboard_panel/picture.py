#!/usr/bin/env python3
# A picture for the clipboard: picture.py FILE WIDTH HEIGHT [noise]
# Hills in the evening, or noise, which no format can make small.
import math
import random
import struct
import sys
import zlib

name, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
rows = bytearray()
random.seed(7)
if len(sys.argv) > 4:
    for y in range(h):
        rows += b"\0" + random.randbytes(3 * w)
else:
    hills = [(0.55, 0.10, 2.1, (92, 88, 130)), (0.68, 0.08, 3.4, (58, 62, 98)), (0.82, 0.06, 5.2, (28, 36, 60))]
    tops = [[(a + b * math.sin(x / w * 6.28 * f / 2 + f) + b / 3 * math.sin(x / w * 25 + f)) * h for x in range(w)] for a, b, f, _ in hills]
    for y in range(h):
        t = y / h
        sky = (int(250 - 40 * (1 - t)), int(120 + 100 * t), int(120 + 40 * (1 - t)))
        rows.append(0)
        for x in range(w):
            color = sky
            for top, hill in zip(tops, hills):
                if y > top[x]:
                    color = hill[3]
            rows += bytes(color)


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


with open(name, "wb") as f:
    f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(rows), 1)) + chunk(b"IEND", b""))

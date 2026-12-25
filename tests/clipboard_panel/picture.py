#!/usr/bin/env python3
# A picture for the clipboard: picture.py FILE WIDTH HEIGHT [noise]
# Hills in the evening, or noise, which no format can make small. The end of the
# name says the format: png, jpg, webp or gif.
import ctypes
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


def png():
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(rows), 1)) + chunk(b"IEND", b"")


# With 216 colors, and codes of nine bits that are never packed.
def gif():
    colors = b"".join(bytes((51 * r, 51 * g, 51 * b)) for r in range(6) for g in range(6) for b in range(6)) + bytes(120)
    level = [(v + 25) // 51 for v in range(256)]
    bits, count, out = 0, 0, bytearray()
    codes = []
    for i in range(w * h):
        if i % 250 == 0:
            codes.append(256)
        r, g, b = dots[3 * i : 3 * i + 3]
        codes.append(36 * level[r] + 6 * level[g] + level[b])
    for code in codes + [257]:
        bits |= code << count
        count += 9
        while count >= 8:
            out.append(bits & 255)
            bits >>= 8
            count -= 8
    out.append(bits)
    parts = b"".join(bytes([len(out[i : i + 255])]) + out[i : i + 255] for i in range(0, len(out), 255))
    return b"GIF89a" + struct.pack("<HHBBB", w, h, 0xF7, 0, 0) + colors + b"," + struct.pack("<HHHHBB", 0, 0, w, h, 0, 8) + parts + b"\0;"


def webp():
    out = ctypes.POINTER(ctypes.c_uint8)()
    make = ctypes.CDLL("libwebp.so.7").WebPEncodeLosslessRGB
    make.restype = ctypes.c_size_t
    return ctypes.string_at(out, make(dots, w, h, 3 * w, ctypes.byref(out)))


def jpg():
    lib = ctypes.CDLL("libturbojpeg.so.0")
    lib.tjInitCompress.restype = ctypes.c_void_p
    out, size = ctypes.POINTER(ctypes.c_uint8)(), ctypes.c_ulong()
    lib.tjCompress2(ctypes.c_void_p(lib.tjInitCompress()), dots, w, 0, h, 0, ctypes.byref(out), ctypes.byref(size), 2, 90, 0)
    return ctypes.string_at(out, size.value)


dots = b"".join(rows[y * (3 * w + 1) + 1 : (y + 1) * (3 * w + 1)] for y in range(h))
with open(name, "wb") as f:
    f.write({"png": png, "jpg": jpg, "webp": webp, "gif": gif}[name.rsplit(".", 1)[1]]())

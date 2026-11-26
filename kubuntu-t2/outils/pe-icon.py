"""Extrait le premier groupe d'icônes (RT_GROUP_ICON) d'un .exe PE en .ico, puis en PNG."""
import io
import struct
import sys

from PIL import Image


def main(exe, out_prefix):
    data = open(exe, "rb").read()
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    nsec = struct.unpack_from("<H", data, pe + 6)[0]
    opt_size = struct.unpack_from("<H", data, pe + 20)[0]
    opt = pe + 24
    magic = struct.unpack_from("<H", data, opt)[0]
    dd = opt + (96 if magic == 0x10B else 112)
    rsrc_rva = struct.unpack_from("<I", data, dd + 2 * 8)[0]
    secs = opt + opt_size
    sections = []
    for i in range(nsec):
        s = secs + 40 * i
        vsize, va, rawsize, rawptr = struct.unpack_from("<IIII", data, s + 8)
        sections.append((va, max(vsize, rawsize), rawptr))

    def off(rva):
        for va, size, raw in sections:
            if va <= rva < va + size:
                return rva - va + raw
        raise ValueError(hex(rva))

    base = off(rsrc_rva)

    def entries(dir_off):
        named, ids = struct.unpack_from("<HH", data, dir_off + 12)
        for i in range(named + ids):
            name, target = struct.unpack_from("<II", data, dir_off + 16 + 8 * i)
            yield name, target

    def leaf(target):
        while target & 0x80000000:
            target = next(entries(base + (target & 0x7FFFFFFF)))[1]
        rva, size = struct.unpack_from("<II", data, base + target)
        return data[off(rva):off(rva) + size]

    types = dict(entries(base))
    icons = {name: leaf(t) for name, t in entries(base + (types[3] & 0x7FFFFFFF))}
    group = leaf(next(entries(base + (types[14] & 0x7FFFFFFF)))[1])
    count = struct.unpack_from("<H", group, 4)[0]
    header = struct.pack("<HHH", 0, 1, count)
    dirs, blobs = b"", b""
    offset = 6 + 16 * count
    for i in range(count):
        w, h, colors, res, planes, bpp, size, icon_id = struct.unpack_from("<BBBBHHIH", group, 6 + 14 * i)
        blob = icons[icon_id]
        dirs += struct.pack("<BBBBHHII", w, h, colors, res, planes, bpp, len(blob), offset + len(blobs))
        blobs += blob
    ico = Image.open(io.BytesIO(header + dirs + blobs))
    sizes = sorted(ico.info.get("sizes", {ico.size}))
    print("tailles :", sizes)
    ico.size = max(sizes)
    img = ico.convert("RGBA")
    for target in (48, 256):
        img.resize((target, target), Image.LANCZOS).save(f"{out_prefix}-{target}.png")


main(sys.argv[1], sys.argv[2])

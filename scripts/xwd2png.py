#!/usr/bin/env python3
"""Converte um quadro XWD (o arquivo Xvfb_screen0 do Xvfb -fbdir) em PNG, com recorte opcional.
Uso: xwd2png.py entrada.xwd saida.png [x y largura altura]"""
import struct
import sys
import zlib

HEADER_FIELDS = 25


def read_xwd(path):
    data = open(path, "rb").read()
    fields = struct.unpack(">" + "I" * HEADER_FIELDS, data[: 4 * HEADER_FIELDS])
    header_size, width, height, bits_per_pixel, bytes_per_line, colormap_entries = (
        fields[0], fields[4], fields[5], fields[11], fields[12], fields[19],
    )
    pixel_offset = header_size + colormap_entries * 12
    if bits_per_pixel != 32:
        raise SystemExit(f"esperava 32 bits por pixel, veio {bits_per_pixel}")
    rows = []
    for y in range(height):
        start = pixel_offset + y * bytes_per_line
        line = data[start : start + width * 4]
        rows.append(bytes(line[i + c] for i in range(0, len(line), 4) for c in (2, 1, 0)))
    return width, height, rows


def write_png(path, width, height, rows):
    raw = b"".join(b"\x00" + row for row in rows)

    def chunk(kind, body):
        crc = zlib.crc32(kind + body) & 0xFFFFFFFF
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", crc)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    open(path, "wb").write(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    )


def main():
    source, target, *box = sys.argv[1:]
    width, height, rows = read_xwd(source)
    if box:
        left, top, box_width, box_height = map(int, box)
        rows = [row[left * 3 : (left + box_width) * 3] for row in rows[top : top + box_height]]
        width, height = box_width, box_height
    write_png(target, width, height, rows)


if __name__ == "__main__":
    main()

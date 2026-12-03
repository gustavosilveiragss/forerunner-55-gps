#!/usr/bin/env python3
"""Lê um .fit do relógio e imprime os registros como CSV, com os campos do desenvolvedor do app (along, off_route,
state, search_mode, search_ms). Uso: fit.py <arquivo.fit> [--resumo]"""
import struct
import sys

SEMICIRCLES = 180.0 / 2**31
FIT_EPOCH = 631065600
BASE_TYPES = {
    0: ("B", 1), 1: ("b", 1), 2: ("B", 1), 3: ("h", 2), 4: ("H", 2), 5: ("i", 4), 6: ("I", 4),
    8: ("f", 4), 9: ("d", 8), 10: ("B", 1), 11: ("H", 2), 12: ("I", 4), 14: ("q", 8), 15: ("Q", 8), 16: ("Q", 8),
}
RECORD = 20
FIELD_DESCRIPTION = 206
RECORD_FIELDS = {253: "timestamp", 0: "lat", 1: "lon", 2: "altitude", 3: "heart_rate", 5: "distance", 6: "speed"}


def decode(raw, base_type, endian):
    kind = base_type & 0x1F
    if kind == 7:
        return raw.split(b"\0")[0].decode("utf-8", "replace")
    if kind not in BASE_TYPES:
        return raw.hex()
    code, size = BASE_TYPES[kind]
    if len(raw) != size:
        return raw.hex()
    return struct.unpack(endian + code, raw)[0]


def parse(data):
    header = data[0]
    position = header
    end = len(data) - 2
    definitions = {}
    dev_names = {}
    records = []

    while position < end:
        head = data[position]
        position += 1
        local = head & 0x0F
        if head & 0x40:
            endian = ">" if data[position + 1] else "<"
            global_number = struct.unpack(endian + "H", data[position + 2 : position + 4])[0]
            count = data[position + 4]
            fields = [tuple(data[position + 5 + 3 * i : position + 8 + 3 * i]) for i in range(count)]
            position += 5 + 3 * count
            developers = []
            if head & 0x20:
                dev_count = data[position]
                developers = [tuple(data[position + 1 + 3 * i : position + 4 + 3 * i]) for i in range(dev_count)]
                position += 1 + 3 * dev_count
            definitions[local] = (global_number, endian, fields, developers)
            continue
        global_number, endian, fields, developers = definitions[local]
        values = {}
        for number, size, base in fields:
            values[number] = decode(data[position : position + size], base, endian)
            position += size
        extra = {}
        for number, size, index in developers:
            extra[(index, number)] = data[position : position + size]
            position += size
        if global_number == FIELD_DESCRIPTION:
            dev_names[(values.get(0), values.get(1))] = (values.get(3), values.get(2))
        elif global_number == RECORD:
            row = {RECORD_FIELDS[k]: v for k, v in values.items() if k in RECORD_FIELDS}
            for key, raw in extra.items():
                name, base = dev_names.get(key, (str(key), 0x86))
                row[name] = decode(raw, base, endian)
            records.append(row)
    return records


def clean(row):
    for axis in ("lat", "lon"):
        if axis in row and row[axis] != 0x7FFFFFFF:
            row[axis] = round(row[axis] * SEMICIRCLES, 6)
    if "speed" in row and row["speed"] != 0xFFFF:
        row["speed"] = round(row["speed"] / 1000, 2)
    if "distance" in row and row["distance"] != 0xFFFFFFFF:
        row["distance"] = round(row["distance"] / 100, 1)
    return row


def main():
    rows = [clean(row) for row in parse(open(sys.argv[1], "rb").read())]
    if "--resumo" in sys.argv:
        stamps = [row["timestamp"] for row in rows if "timestamp" in row]
        print("registros", len(rows), "duracao_s", stamps[-1] - stamps[0] if stamps else 0)
        print("distancia_m", rows[-1].get("distance"))
        return
    columns = ["timestamp", "lat", "lon", "speed", "distance", "along", "off_route", "state", "search_mode", "search_ms"]
    print(",".join(columns))
    for row in rows:
        print(",".join(str(row.get(column, "")) for column in columns))


main()

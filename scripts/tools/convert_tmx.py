#!/usr/bin/env python3
"""Convert Tiled TMX maps to TMJ format compatible with map_loader.gd."""

import xml.etree.ElementTree as ET
import json
import os

GODOT_ROOT = "/Users/joaquinbecchio/legacy-of-ashes"


def abs_to_res(abs_path: str) -> str:
    rel = os.path.relpath(abs_path, GODOT_ROOT)
    return "res://" + rel.replace("\\", "/")


def parse_tsx(tsx_path: str) -> dict:
    tree = ET.parse(tsx_path)
    root = tree.getroot()
    tsx_dir = os.path.dirname(tsx_path)

    columns   = int(root.get("columns", 1))
    tilecount = int(root.get("tilecount", 0))
    name      = root.get("name", os.path.splitext(os.path.basename(tsx_path))[0])

    image_el = root.find("image")
    if image_el is None:
        return {}

    img_src   = image_el.get("source", "")
    abs_image = os.path.normpath(os.path.join(tsx_dir, img_src))
    if not os.path.exists(abs_image):
        print(f"  WARNING: image not found: {abs_image}")
        return {}

    return {
        "name":      name,
        "columns":   columns,
        "tilecount": tilecount,
        "image":     abs_to_res(abs_image),
    }


def convert(tmx_path: str, out_path: str) -> None:
    print(f"Converting: {os.path.basename(tmx_path)}")
    tree = ET.parse(tmx_path)
    root = tree.getroot()
    tmx_dir = os.path.dirname(tmx_path)

    map_w  = int(root.get("width"))
    map_h  = int(root.get("height"))
    tile_w = int(root.get("tilewidth",  32))
    tile_h = int(root.get("tileheight", 32))

    tilesets = []
    for ts_el in root.findall("tileset"):
        firstgid = int(ts_el.get("firstgid"))
        source   = ts_el.get("source", "")

        # skip internal Tiled automapping tileset
        if source.startswith(":/"):
            continue

        tsx_path = os.path.normpath(os.path.join(tmx_dir, source))
        if not os.path.exists(tsx_path):
            print(f"  WARNING: TSX not found: {tsx_path}")
            continue

        info = parse_tsx(tsx_path)
        if not info:
            continue

        info["firstgid"] = firstgid
        tilesets.append(info)
        print(f"  + {info['name']}  (firstgid={firstgid}, cols={info['columns']})")

    layers = []
    for layer_el in root.findall("layer"):
        name    = layer_el.get("name", "layer")
        visible = layer_el.get("visible", "1") != "0"
        w = int(layer_el.get("width",  map_w))
        h = int(layer_el.get("height", map_h))

        data_el  = layer_el.find("data")
        if data_el is None:
            continue
        encoding = data_el.get("encoding", "xml")

        if encoding == "csv":
            raw  = data_el.text.strip()
            data = [int(x) for x in raw.replace("\n", "").split(",")]
        else:
            data = [int(t.get("gid", 0)) for t in data_el.findall("tile")]

        layers.append({
            "name":    name,
            "type":    "tilelayer",
            "width":   w,
            "height":  h,
            "visible": visible,
            "data":    data,
        })

    tmj = {
        "width":      map_w,
        "height":     map_h,
        "tilewidth":  tile_w,
        "tileheight": tile_h,
        "infinite":   False,
        "tilesets":   tilesets,
        "layers":     layers,
    }

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(tmj, f, indent=1)
    print(f"  → {out_path}\n")


if __name__ == "__main__":
    BASE = GODOT_ROOT

    convert(
        os.path.join(BASE, "assets/images/tilesets/epic-rpg/village/Epic RPG World - The Village V2.1/TiledMap Editor/sample map.tmx"),
        os.path.join(BASE, "assets/data/maps/valdrek_demo.tmj"),
    )

    convert(
        os.path.join(BASE, "assets/images/tilesets/epic-rpg/old-prision/EPIC RPG World Pack - Old Prison V1.7.1/TiledMap Editor New/Old Prison example map.tmx"),
        os.path.join(BASE, "assets/data/maps/old_prison_demo.tmj"),
    )

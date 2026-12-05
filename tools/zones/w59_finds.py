#!/usr/bin/env python3
"""Wave 59 finds: puts a detectorist or fossil hunter in each finds site's zone (data/finds.json), the Finds Liaison
Officer in the Potteries Museum, and gives Poole's fossil hunter her trips to Charmouth and the Isle of Wight.

Spots come from tools/zones/w59_finds_spots.gd (reachable, on the right ground, eight free tiles round). The NPC is
written as text into the zone's "npcs" list so the rest of the file keeps its formatting. Idempotent: an NPC whose
id is already there is left alone. Run from the repo root: python3 tools/zones/w59_finds.py
"""
import json
import re

# zone -> (site id or "museum", x, y, sprite, name)
LOCALS = [
    ("the_roaches", "roaches", 27, 3, "hiker", "Club Detectorist"),
    ("the_fens", "fens", 39, 56, "farmer", "Detectorist"),
    ("yorkshire_wolds", "wolds", 4, 26, "villager_3", "Detectorist"),
    ("south_downs", "downs", 28, 3, "hillwalker", "Detectorist"),
    ("galloway", "galloway", 30, 48, "ghillie", "Detectorist"),
    ("kent_downs", "kent", 3, 17, "villager_2", "Detectorist"),
    ("cotswolds", "cotswolds", 3, 29, "villager_4", "Detectorist"),
    ("the_broads", "broads", 3, 33, "villager_6", "Detectorist"),
    ("somerset_levels", "somerset", 38, 3, "farmer", "Detectorist"),
    ("sefton_coast", "sefton", 14, 100, "villager_1", "Beach Detectorist"),
    ("northumberland_coast", "northumberland", 55, 4, "fisher", "Beach Detectorist"),
    ("gower", "gower", 80, 4, "surfer", "Beach Detectorist"),
    ("whitby", "whitby", 8, 8, "explorer", "Fossil Hunter"),
    ("norwich", "hunstanton", 3, 45, "student", "Fossil Hunter"),
    ("somerset_levels", "kilve", 20, 3, "explorer", "Fossil Hunter"),
    ("glamorgan_coast", "glamorgan", 12, 24, "hiker", "Fossil Hunter"),
    ("trotternish", "staffin", 38, 5, "birdwatcher", "Fossil Hunter"),
    ("stoke_museum", "museum", 8, 4, "villager_5", "Finds Liaison Officer"),
]


def add_npc(zone, sid, x, y, sprite, name):
    path = "data/zones/%s.json" % zone
    text = open(path, encoding="utf-8").read()
    npc_id = "finds_" + sid
    if '"id": "%s"' % npc_id in text:
        return False
    m = re.search(r'\n( *)"npcs": \[\n( *)\{', text)
    if m:
        ind = m.group(2)
        inner = ind + " "
    else:
        m = re.search(r'\n( *)"npcs": \[\]', text)
        ind = m.group(1) + " "
        inner = ind + " "
    fields = [("id", npc_id), ("sprite", sprite), ("x", x), ("y", y), ("facing", "down"), ("move", "still"),
              ("script", npc_id), ("script_file", "finds"), ("name", name)]
    body = ",\n".join('%s"%s": %s' % (inner, k, json.dumps(v, ensure_ascii=False)) for k, v in fields)
    block = "%s{\n%s\n%s}" % (ind, body, ind)
    if '"npcs": []' in text and not re.search(r'"npcs": \[\n', text):
        text = text.replace('"npcs": []', '"npcs": [\n%s\n%s]' % (block, ind[:-1]), 1)
    else:
        start = text.index('"npcs": [\n') + len('"npcs": [\n')
        text = text[:start] + block + ",\n" + text[start:]
    json.loads(text)
    open(path, "w", encoding="utf-8").write(text)
    return True


def poole_trips():
    """Poole's fossil hunter (landsky_anning) keeps her Mary Anning speech for the first time, then offers the trips."""
    path = "data/dialogue/poole.json"
    raw = open(path, encoding="utf-8").read()
    d = json.loads(raw)
    s = d["landsky_anning"]
    if any(c.get("do") == "if" and c.get("flag") == "landsky_anning" for c in s):
        return False
    trip = {"do": "fossil", "sites": ["charmouth", "wight"], "who": "Fossil Hunter"}
    d["landsky_anning"] = [{"do": "if", "flag": "landsky_anning", "then": [trip], "else": s + [trip]}]
    out = json.dumps(d, indent=1, ensure_ascii=False)
    open(path, "w", encoding="utf-8").write(out + ("\n" if raw.endswith("\n") else ""))
    return True


if __name__ == "__main__":
    for row in LOCALS:
        print(row[0], row[1], "added" if add_npc(*row) else "already there")
    print("poole trips", "added" if poole_trips() else "already there")

"""Step 1 of the Wowhead re-check: fingerprint every recipe in Tools/data/<profession>.json.

    python3 Tools/whcheck/fingerprints.py > /tmp/b509.json

Prints {profession: 1018 hex chars}: recipes hashed (FNV-1a over UTF-16 units of the compact JSON row) into 509
buckets by spellID % 509, 2 hex chars per bucket. browser.js computes the same from Wowhead's live page, so
only buckets that differ need a closer look."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "data")
PROFS = ["blacksmithing", "mining", "enchanting", "cooking", "firstaid", "leatherworking", "alchemy", "tailoring", "engineering"]

def fnv(s):
    h = 0x811c9dc5; b = s.encode("utf-16-le")
    for i in range(0, len(b), 2):
        h ^= b[i] | (b[i + 1] << 8); h = (h * 0x01000193) & 0xffffffff
    return format(h, "08x")

def row_json(r): return json.dumps(r, ensure_ascii=False, separators=(",", ":"))

if __name__ == "__main__":
    out = {}
    for f in PROFS:
        d = json.load(open(os.path.join(ROOT, f + ".json"), encoding="utf-8"))
        rs = list(d["professions"].values())[0]["recipes"]
        B = {}
        for r in sorted(rs, key=lambda r: r[0]):
            B.setdefault(r[0] % 509, []).append(f"{r[0]}:{fnv(row_json(r))}")
        out[f] = "".join(fnv(",".join(B.get(i, [])))[:2] for i in range(509))
    print(json.dumps(out, separators=(",", ":")))

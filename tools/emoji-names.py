#!/usr/bin/env python3
"""Packs the names of emoji and symbols for the Shell: src/shell/emoji_names.txt

    tools/emoji-names.py FOLDER

FOLDER has these files of the Unicode Consortium, whose license stays at the
head of the result:
    emoji-test.txt   unicode.org/Public/emoji/latest
    UnicodeData.txt  unicode.org/Public/UCD/latest/ucd
    en.xml           common/annotations of CLDR
    derived.xml      common/annotationsDerived/en.xml of CLDR
    license.txt      unicode.org/license.txt
Nothing runs this by itself. Run it when there is a new version of Unicode.

One line for each: SIGN, name, other words to find it, version of emoji times
ten, with a tab between. A group begins with "=="
and a tab, and the first one ends the license. In a sign \\1 is the place of
a skin tone, and \\2 as well, but without a tone U+FE0F stands there.
"""
import re
import sys
import unicodedata
import xml.etree.ElementTree as xml
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
FOLDER = Path(sys.argv[1])
TONES = "\U0001f3fb\U0001f3fc\U0001f3fd\U0001f3fe\U0001f3ff"
VS = "\ufe0f"

names, words = {}, {}
for file in ("en.xml", "derived.xml"):
    for a in xml.parse(FOLDER / file).iter("annotation"):
        if a.get("type") == "tts":
            names[a.get("cp")] = a.text.strip()
        else:
            words[a.get("cp")] = [w.strip() for w in a.text.split("|")]
points = {}
for line in (FOLDER / "UnicodeData.txt").read_text().splitlines():
    f = line.split(";")
    if not f[1].startswith("<"):
        points[chr(int(f[0], 16))] = f[1].lower()


def plain(text):
    return "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c)).lower()


def entry(sign, name, version):
    bare = re.sub("[\1\2%s]" % VS, "", sign)
    known = set(re.split(r"[^\w]+", name.lower()))
    more = []
    for phrase in words.get(bare, []) + [plain(name), "" if version else points.get(bare, "")]:
        for w in re.split(r"[\s:,()]+", phrase.lower()):
            for form in (w, plain(w)):
                if form and form not in known:
                    known.add(form)
                    more.append(form)
    return "\t".join((sign, name[0].upper() + name[1:], " ".join(more), str(version)))


# ---- Emoji -------------------------------------------------------------------

GROUPS = {
    "Smileys & Emotion": ("Smileys", "\U0001f600"), "People & Body": ("People", "\U0001f44b"),
    "Animals & Nature": ("Animals and nature", "\U0001f43b"), "Food & Drink": ("Food and drink", "\U0001f354"),
    "Travel & Places": ("Travel and places", "\U0001f697"), "Activities": ("Activities", "\u26bd"),
    "Objects": ("Objects", "\U0001f4a1"), "Symbols": ("Symbols", "\u2764" + VS), "Flags": ("Flags", "\U0001f3c1"),
}
listed, order, group = {}, [], None
for line in (FOLDER / "emoji-test.txt").read_text().splitlines():
    if line.startswith("# group:"):
        group = line[9:].strip()
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# \S+ E([\d.]+) (.*)", line)
    if m:
        sign = "".join(chr(int(p, 16)) for p in m[1].split())
        listed[sign] = (group, round(float(m[2]) * 10), m[3])
        order.append(sign)


def toned(template, tone):
    return template.replace("\1", tone).replace("\2", tone)


def template(sign):
    """Where the tones go, so that all five of them are signs of the list."""
    marks = [i for i in range(1, len(sign) + 1)]
    for count in (1, 2):
        for first in marks:
            for second in marks if count == 2 else [None]:
                if second is not None and second <= first:
                    continue
                out, i = "", 0
                while i < len(sign):
                    out += sign[i]
                    i += 1
                    if i in (first, second):
                        if i < len(sign) and sign[i] == VS:
                            out += "\2"
                            i += 1
                        else:
                            out += "\1"
                if all(toned(out, t) in listed for t in TONES):
                    return out
    return None


out, last, seen, with_tone = [], None, set(), 0
for sign in order:
    group, version, name = listed[sign]
    if any(t in sign for t in TONES):
        continue
    if group != last:
        out.append("==\t%s\t%s" % GROUPS[group])
        last = group
    form = template(sign)
    with_tone += form is not None
    seen.add(sign.replace(VS, ""))
    out.append(entry(form or sign, name, version))

# ---- Symbols -----------------------------------------------------------------


def span(a, b):
    return [chr(c) for c in range(a, b + 1)]


SYMBOLS = [
    ("Arrows", "\u2192", list("→←↑↓↔↕↗↖↘↙⇒⇐⇔") + span(0x2190, 0x21FF) + span(0x27F0, 0x27FF)),
    ("Currency", "\u20ac", list("€$£¥¢¤ƒ") + span(0x20A0, 0x20C1)),
    ("Mathematics", "\u2211", list("+−×÷=≠≈<>≤≥±∞√%‰¼½¾") + span(0x2150, 0x215E) + list("⁰¹²³") + span(0x2074, 0x208E)
        + span(0x2200, 0x22FF) + span(0x2A00, 0x2A06)),
    ("Greek letters", "\u03a9", span(0x3B1, 0x3C9) + span(0x391, 0x3A9)),
    ("Punctuation and signs", "\u00a7", list("–—…·•“”‘’„‚«»‹›¡¿§¶†‡′″°©®™℠ªº№℃℉ℓΩ℮&@#*^~|¦\\_") + span(0x2010, 0x2015)
        + list("⁂⁇⁈⁉‽※⌘⌥⇧⌃⎋⏎⌫⌦␣")),
    ("Shapes", "\u2605", list("★☆✓✔✗✘☐☑☒♠♥♦♣♤♡♢♧♩♪♫♬♭♮♯") + span(0x25A0, 0x25FF) + span(0x2701, 0x27BE) + span(0x2600, 0x26FF)
        + span(0x2B00, 0x2BFF) + span(0x2500, 0x259F)),
]
done = set()
for title, sign, signs in SYMBOLS:
    out.append("==\t%s\t%s" % (title, sign))
    for c in signs:
        # Those that are drawn as emoji by themselves are there already.
        if c in done or c not in points or c + VS in listed and title not in ("Arrows", "Punctuation and signs") or c in listed:
            continue
        done.add(c)
        out.append(entry(c, names.get(c) or points[c], 0))

license_text = (FOLDER / "license.txt").read_text().strip()
head = "Names and words from the Unicode Character Database and CLDR, packed by tools/emoji-names.py.\n\n" + license_text
result = "".join("# %s\n" % line if line else "#\n" for line in head.splitlines()) + "\n".join(out) + "\n"
(HERE / "src/shell/emoji_names.txt").write_text(result)
print(len(result.encode()), "bytes,", len(out), "lines,", with_tone, "with skin tones")
missing = {s for s in listed if any(t in s for t in TONES)}
made = {toned(l.split("\t")[0], t) for l in out if "\1" in l or "\2" in l for t in TONES}
print("single tones that are missing:", len([s for s in missing - made if len({c for c in s if c in TONES}) == 1]))

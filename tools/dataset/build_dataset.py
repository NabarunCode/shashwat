#!/usr/bin/env python3
"""Build data/gita.json and data/arnold.json from the raw sources in data/raw/.

Usage:  pip install indic_transliteration==2.3.*
        python3 tools/dataset/build_dataset.py
Then:   python3 tools/dataset/check_dataset.py      (counts and cross-check)

Every correction to the source Sanskrit is listed in CORRECTIONS below with
the reason, so the text can be reviewed by the Sanskrit scholar.
"""
import json
import re
from pathlib import Path

from indic_transliteration import sanscript

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "data" / "raw"
OUT = ROOT / "data"

# Standard 700-verse count (Gita Press / Shankara vulgate).
VERSE_COUNTS = [47, 72, 43, 42, 29, 47, 30, 28, 34, 42, 55, 20, 34, 27, 20, 24, 28, 78]

CHAPTERS = [
    # (Sanskrit name, plain English name written for this app)
    ("अर्जुनविषादयोग", "Arjuna's Despair"),
    ("साङ्ख्ययोग", "The Path of Knowledge"),
    ("कर्मयोग", "The Path of Action"),
    ("ज्ञानकर्मसंन्यासयोग", "Knowledge and Action"),
    ("कर्मसंन्यासयोग", "Letting Go of Action"),
    ("ध्यानयोग", "Meditation"),
    ("ज्ञानविज्ञानयोग", "Knowledge and Wisdom"),
    ("अक्षरब्रह्मयोग", "The Imperishable"),
    ("राजविद्याराजगुह्ययोग", "The Royal Secret"),
    ("विभूतियोग", "Divine Glories"),
    ("विश्वरूपदर्शनयोग", "The Vision of the Cosmic Form"),
    ("भक्तियोग", "The Path of Devotion"),
    ("क्षेत्रक्षेत्रज्ञविभागयोग", "The Field and Its Knower"),
    ("गुणत्रयविभागयोग", "The Three Qualities"),
    ("पुरुषोत्तमयोग", "The Supreme Person"),
    ("दैवासुरसम्पद्विभागयोग", "Divine and Demonic Natures"),
    ("श्रद्धात्रयविभागयोग", "Three Kinds of Faith"),
    ("मोक्षसंन्यासयोग", "Freedom Through Letting Go"),
]

# Plain chapter names in Hindi and Kolkata-style Bengali (D22), same order
CHAPTER_NAMES_HI_BN = [
    ("अर्जुन का विषाद", "অর্জুনের বিষাদ"),
    ("ज्ञान का मार्ग", "জ্ঞানের পথ"),
    ("कर्म का मार्ग", "কর্মের পথ"),
    ("ज्ञान और कर्म", "জ্ঞান আর কর্ম"),
    ("कर्म का त्याग", "কর্ম ছেড়ে দেওয়া"),
    ("ध्यान", "ধ্যান"),
    ("ज्ञान और विज्ञान", "জ্ঞান আর বিজ্ঞান"),
    ("अविनाशी ब्रह्म", "অবিনাশী ব্রহ্ম"),
    ("राजविद्या, परम रहस्य", "রাজবিদ্যা, পরম রহস্য"),
    ("दिव्य विभूतियाँ", "দিব্য বিভূতি"),
    ("विश्वरूप का दर्शन", "বিশ্বরূপ দর্শন"),
    ("भक्ति का मार्ग", "ভক্তির পথ"),
    ("क्षेत्र और क्षेत्रज्ञ", "ক্ষেত্র আর ক্ষেত্রজ্ঞ"),
    ("तीन गुण", "তিন গুণ"),
    ("पुरुषोत्तम", "পুরুষোত্তম"),
    ("दैवी और आसुरी स्वभाव", "দৈবী আর আসুরী স্বভাব"),
    ("तीन प्रकार की श्रद्धा", "তিন রকম শ্রদ্ধা"),
    ("त्याग से मुक्ति", "ত্যাগে মুক্তি"),
]

SPEAKERS = {
    "धृतराष्ट्र उवाच": "dhritarashtra",
    "सञ्जय उवाच": "sanjaya",
    "संजय उवाच": "sanjaya",
    "अर्जुन उवाच": "arjuna",
    "श्री भगवानुवाच": "krishna",
}
SPEAKER_LINE = {  # one spelling per speaker in the output
    "dhritarashtra": "धृतराष्ट्र उवाच",
    "sanjaya": "सञ्जय उवाच",
    "arjuna": "अर्जुन उवाच",
    "krishna": "श्रीभगवानुवाच",
}

# Corrections to the gitasupersite text, keyed by SOURCE id (before ch 13 renumbering).
# Each was found by diffing against the vedicscriptures text and checked against the
# standard (Gita Press) reading. (old, new, reason)
CORRECTIONS = {
    "2.31": [("युद्धाछ्रेयो", "युद्धाच्छ्रेयो", "missing च् (typo)")],
    "2.33": [("अथ चैत्त्वमिमं", "अथ चेत्त्वमिमं", "चेत् not चैत् (typo)")],
    "4.29": [("जुह्वति प्राण प्राणे", "जुह्वति प्राणं प्राणे", "missing anusvara")],
    "6.32": [("दुःखं सः योगी", "दुःखं स योगी", "sandhi: स before consonant")],
    "9.21": [("एव त्रयीधर्म", "एवं त्रयीधर्म", "missing anusvara")],
    "11.54": [("ज्ञातुं दृष्टुं", "ज्ञातुं द्रष्टुं", "द्रष्टुम् (to see)")],
    "15.4": [("परिमार्गितव्य\n", "परिमार्गितव्यं\n", "missing anusvara")],
    "16.1": [("सत्त्वसंशुद्धिः ज्ञानयोग", "सत्त्वसंशुद्धिर्ज्ञानयोग", "sandhi")],
    "16.20": [("असुरीं योनिमापन्ना", "आसुरीं योनिमापन्ना", "आसुरीम् (demonic)")],
    "17.23": [("तत्सदिति", "ॐ तत्सदिति", "ॐ missing at start")],
}

# 1.20 / 1.21: the source puts the half-line "हृषीकेशं तदा वाक्यमिदमाह महीपते" (Sanjaya
# speaking) under Arjuna in 1.21. Standard editions end 1.20 with it.
MOVED_LINE = "हृषीकेशं तदा वाक्यमिदमाह महीपते।"

# Wisdom path (decision D9): every verse Krishna speaks, plus Arjuna's questions and
# crisis, plus a few key narrated verses. Left out: battle scenes, lists of warriors,
# and Arjuna's long argument about family and caste in 1.33-1.44.
WISDOM_SKIP = {"1.21", "1.22", "1.23", "1.33", "1.34", "1.36", "1.37", "1.38", "1.39",
               "1.40", "1.41", "1.42", "1.43", "1.44"}
WISDOM_ADD = {"1.1", "1.47", "11.12", "11.13", "18.74", "18.76", "18.77", "18.78"}


# Reading groups (decision D10): runs of verses that form one sentence or one
# moment, shown together as one card. Verse numbers stay the same. Chapters 7 to
# 18 are grouped when their English is written.
GROUPS = [
    ("1.2", "1.3"), ("1.4", "1.6"), ("1.7", "1.9"), ("1.15", "1.18"), ("1.20", "1.23"),
    ("1.24", "1.25"), ("1.26", "1.30"), ("1.33", "1.34"), ("1.38", "1.39"),
    ("2.42", "2.44"), ("2.62", "2.63"),
    ("3.10", "3.12"), ("3.17", "3.18"), ("3.22", "3.24"),
    ("4.25", "4.30"),
    ("5.8", "5.9"), ("5.27", "5.28"),
    ("6.11", "6.14"), ("6.20", "6.23"), ("6.24", "6.25"), ("6.37", "6.38"),
    ("8.1", "8.2"), ("8.9", "8.10"), ("8.12", "8.13"),
    ("10.4", "10.5"), ("10.12", "10.13"),
    ("11.9", "11.11"), ("11.26", "11.27"), ("11.41", "11.42"),
    ("12.3", "12.4"), ("12.6", "12.7"), ("12.13", "12.14"), ("12.18", "12.19"),
    ("13.5", "13.6"), ("13.7", "13.11"),
    ("14.22", "14.25"),
    ("15.3", "15.4"),
    ("16.1", "16.3"), ("16.11", "16.12"), ("16.13", "16.15"),
    ("17.5", "17.6"),
    ("18.36", "18.37"), ("18.51", "18.53"),
]


# Reading passages, for "Continue the reading": each chapter split into
# sections of about 5 to 15 verses that read as one scene or one teaching.
# Every verse belongs to exactly one passage, and no group (above) is split.
PASSAGES = {
    1: [1, 12, 20, 31, 40],
    2: [1, 11, 22, 31, 39, 54, 64],
    3: [1, 9, 17, 27, 36],
    4: [1, 11, 19, 25, 34],
    5: [1, 7, 13, 22],
    6: [1, 10, 18, 29, 37],
    7: [1, 8, 13, 20],
    8: [1, 5, 17, 23],
    9: [1, 11, 20, 26],
    10: [1, 12, 19, 30],
    11: [1, 9, 15, 23, 32, 47],
    12: [1, 8, 13],
    13: [0, 7, 19, 27],
    14: [1, 5, 14, 21],
    15: [1, 7, 12, 16],
    16: [1, 6, 13, 21],
    17: [1, 7, 14, 23],
    18: [1, 13, 19, 29, 41, 49, 57, 67],
}

# Placeholder picture motifs, drawn by the app until the FLUX cards exist.
# The Gita's own images first; every other verse gets a varied scene picked
# from its number, so neighbouring cards still look different.
PICTURES = {
    "1.1": "chariot", "1.21": "chariot", "1.24": "chariot",
    **{f"1.{n}": "conch" for n in range(12, 20)},
    "1.26": "bow", "1.47": "bow",  # the bow slips (1.30), is laid down (1.47)
    "2.22": "clothes", "2.58": "tortoise", "2.67": "boat", "2.70": "ocean",
    "3.38": "mirror", "4.37": "fire", "5.10": "lotus", "6.19": "lamp",
    "6.34": "wind", "15.1": "tree", "15.2": "tree", "15.3": "tree", "15.4": "tree",
}


def passage_index(counts):
    idx = {}
    for ch, starts in PASSAGES.items():
        last = counts[ch - 1]
        for i, a in enumerate(starts):
            b = starts[i + 1] - 1 if i + 1 < len(starts) else last
            assert a <= b, (ch, a, b)
            for n in range(a, b + 1):
                idx[f"{ch}.{n}"] = {"start": f"{ch}.{a}", "end": f"{ch}.{b}"}
    return idx


def group_index():
    idx = {}
    for start, end in GROUPS:
        ch, a = map(int, start.split("."))
        ch2, b = map(int, end.split("."))
        assert ch == ch2 and a < b, (start, end)
        for n in range(a, b + 1):
            assert f"{ch}.{n}" not in idx, f"{ch}.{n} in two groups"
            idx[f"{ch}.{n}"] = {"start": start, "end": end}
    return idx


def kind_of(speaker):
    return {"krishna": "teaching", "arjuna": "question"}.get(speaker, "narration")


def in_wisdom(vid, speaker, extra):
    if extra:
        return False
    if vid in WISDOM_ADD:
        return True
    return speaker in ("krishna", "arjuna") and vid not in WISDOM_SKIP


CONS = "[क-हक़-य़]"


def clean(text):
    """Fix encoding faults common to the source and return (speaker_line, lines)."""
    t = re.sub(r"्ि(" + CONS + ")", r"्\1ि", text)   # i-sign typed before conjunct
    t = re.sub(r"(" + CONS + ")ि्र", r"\1्रि", t)      # ति्र -> त्रि
    t = t.replace("श्रृ", "शृ").replace(":", "ः").replace("ृ़", "ॄ")  # nukta typed for long ṝ
    t = t.replace("़", "")  # Sanskrit has no nukta; stray ones are typing faults
    t = re.sub(r"[।|]{2}\s*[\d.]+\s*[।|]{1,2}", "", t)   # trailing verse number
    lines = [l.strip() for l in re.split(r"\n+", t) if l.strip()]
    speaker = None
    if lines and lines[0] in SPEAKERS:
        speaker = SPEAKERS[lines.pop(0)]
    lines = [l.replace("।।", "॥") for l in lines]
    if not lines[-1].endswith("॥"):
        lines[-1] = lines[-1].rstrip("।") + "॥"
    return speaker, lines


def iast(lines):
    out = []
    for l in lines:
        s = sanscript.transliterate(l, sanscript.DEVANAGARI, sanscript.IAST)
        s = s.replace("~", "m̐").replace("''", "").replace("||", "").replace("|", "").replace("॥", "").replace("।", "")
        out.append(s.strip())
    return "\n".join(out)


def bengali(lines):
    out = []
    for l in lines:
        s = sanscript.transliterate(l, sanscript.DEVANAGARI, sanscript.BENGALI)
        # khanda-ta: t with virama, unless it starts a conjunct written as one glyph
        s = re.sub(r"ত্(?![তথনমযরবল])", "ৎ", s)
        # Bengali convention: y between vowels is written য় (antastha ya), not য
        s = re.sub(r"(?<![\s্।॥\-])য(?!্)", "য়", s)
        s = re.sub(r"^য়", "য", s)
        out.append(s)
    return "\n".join(out)


def bengali_name(sa):
    """Chapter name in Bengali script. Compound members keep য at their start
    (কর্মযোগ), but traya ends in য় (গুণত্রয়বিভাগযোগ)."""
    s = sanscript.transliterate(sa, sanscript.DEVANAGARI, sanscript.BENGALI)
    return re.sub(r"ত্রয(?![়্])", "ত্রয়", s)


DEV_DIGITS = str.maketrans("०१२३४५६७८९", "0123456789")
BESANT_FILE = "besant/Bhagavad-Gita_(Besant_4th)_Discourse_{}.txt"


def parse_besant(ch):
    """Return {verse_number: (sanskrit_block, english)} for one Besant chapter.

    The Wikisource text prints each verse as Sanskrit ending in "॥ n ॥",
    then the English ending in "(n)". We key on the Sanskrit number, so the
    English is tied to the verse the book itself prints it under.
    """
    t = (RAW / BESANT_FILE.format(ch)).read_text("utf-8")
    marks = list(re.finditer(r"॥\s*([०-९]+)\s*॥", t))
    out, prev = {}, 0
    for i, m in enumerate(marks):
        n = int(m.group(1).translate(DEV_DIGITS))
        nxt = marks[i + 1].start() if i + 1 < len(marks) else len(t)
        eng = []
        for line in t[m.end():nxt].split("\n"):
            if re.search(r"[\u0900-\u097F]", line) or line.strip() == "* * *":
                break
            line = line.strip()
            if not line or re.fullmatch(r"[A-Za-zâîûÂÎÛ\s]+said:", line):
                continue  # blank, or speaker label ("Arjuna said:"); speaker is its own field
            eng.append(line)
        text = " ".join(eng)
        text = re.sub(r"\[\d+\]", "", text)              # footnote marks
        text = re.sub(r"[\u200b-\u200f\u2060\ufeff]", "", text).strip()  # invisible joiners
        text = re.sub(r"\s*\(\d+\)?\s*$", "", text).strip()  # trailing "(n)"
        if text and n not in out:
            out[n] = (t[prev:m.end()], text)
        prev = m.end()
    return out


def build_verses():
    raw = json.loads((RAW / "gitasupersite_devanagari.json").read_text("utf-8"))
    for sid, fixes in CORRECTIONS.items():
        for old, new, _ in fixes:
            assert old in raw[sid], (sid, old)
            raw[sid] = raw[sid].replace(old, new)
    parsed = {sid: clean(t) for sid, t in raw.items()}

    # move the half-line from 1.21 to 1.20
    sp, l21 = parsed["1.21"]
    assert l21[0] == MOVED_LINE, l21
    parsed["1.21"] = (sp, l21[1:])
    sp20, l20 = parsed["1.20"]
    parsed["1.20"] = (sp20, [l20[0], l20[1].replace("॥", "।"), MOVED_LINE.replace("।", "॥")])

    besant = {ch: parse_besant(ch) for ch in range(1, 19)}
    own = json.loads((OUT / "translations" / "en_shashwat.json").read_text("utf-8"))["verses"]
    # Hindi and Bengali Plain, written for Shashwat (D22); may be partial while in progress
    own_hi_bn = {}
    for lang in ("hi", "bn"):
        f = OUT / "translations" / f"{lang}_shashwat.json"
        own_hi_bn[lang] = json.loads(f.read_text("utf-8"))["verses"] if f.exists() else {}
    # Besant follows the source's 1.20/1.21 split; move the same clause in English.
    clause = "And spake this word to Hrishîkesha, O Lord of Earth: "
    sa21, en21 = besant[1][21]
    assert en21.startswith(clause), en21
    sa20, en20 = besant[1][20]
    besant[1][20] = (sa20, en20.rstrip(",") + ", and spake this word to Hrishîkesha, O Lord of Earth:")
    besant[1][21] = (sa21, en21[len(clause):])

    groups = group_index()
    passages = passage_index(VERSE_COUNTS)
    verses, current = [], None
    for sid in raw:
        ch, v = map(int, sid.split("."))
        speaker, lines = parsed[sid]
        extra = False
        if ch == 13:  # source counts Arjuna's question as 13.1; standard numbering omits it
            v -= 1
            extra = v == 0
        if speaker:
            current = speaker
        vid = f"{ch}.{v}"
        # Besant, like the source, counts Arjuna's question as 13.1
        b = besant[ch].get(v + 1 if ch == 13 else v)
        en_classic = b[1] if b else None
        mine = own.get(vid, {})
        en = {"faithful": mine.get("faithful"), "plain": mine.get("plain"), "everyday": None,
              "classic": en_classic}
        en_src = {k: "en-shashwat" for k in ("faithful", "plain") if en[k]}
        if en_classic:
            en_src["classic"] = "en-besant"
        verses.append({
            "id": vid,
            "chapter": ch,
            "verse": v,
            "extra": extra,
            "speaker": current,
            "speaker_line": SPEAKER_LINE[speaker] if speaker else None,
            "kind": kind_of(current),            # teaching | question | narration
            "wisdom": in_wisdom(vid, current, extra),  # on the Wisdom path
            "group": groups.get(vid),            # read together with neighbours (D10)
            "devanagari": "\n".join(lines),
            "bengali": bengali(lines),
            "iast": iast(lines),
            "words": [],
            "translations": {
                "en": en,
                **{lang: {"faithful": None, "plain": own_hi_bn[lang].get(vid, {}).get("plain"),
                          "everyday": None} for lang in ("hi", "bn")},
            },
            # which source each filled translation comes from (ids in "sources")
            "translation_sources": {"en": en_src, **{
                lang: {"plain": f"{lang}-shashwat"} for lang in ("hi", "bn")
                if own_hi_bn[lang].get(vid, {}).get("plain")}},
            "passage": passages.get(vid),
            "picture": {"motif": PICTURES[vid]} if vid in PICTURES else None,
            "sources": ["sa-gitasupersite"] + (["corrected"] if sid in CORRECTIONS or sid in ("1.20", "1.21") else []),
        })
    # a group is never split by the Wisdom path: if any verse in it is on the path, all are
    for g in {tuple(v["group"].values()) for v in verses if v["group"]}:
        members = [v for v in verses if v["group"] and tuple(v["group"].values()) == g]
        if any(v["wisdom"] for v in members):
            for v in members:
                v["wisdom"] = True
    # every verse has a passage, and a group never crosses a passage edge
    for v in verses:
        assert v["passage"], v["id"]
        if v["group"]:
            g = v["group"]
            assert passages[g["start"]] == passages[g["end"]], g
    return verses


def build_arnold():
    txt = (RAW / "gutenberg_2388_arnold.txt").read_text("utf-8")
    body = txt[txt.index("\nCHAPTER I\n"):txt.index("End of the Project Gutenberg")]
    notes_at = body.index("[FN#1] ")
    text, notes = body[:notes_at], body[notes_at:]
    footnotes = {int(m.group(1)): " ".join(m.group(2).split())
                 for m in re.finditer(r"\[FN#(\d+)\]\s+(.*?)(?=\n\[FN#|\Z)", notes, re.S)}
    parts = re.split(r"\n\s*CHAPTER ([IVXL]+)\s*\n", "\n" + text)
    chapters = []
    for i in range(1, len(parts), 2):
        n = len(chapters) + 1
        chunk = parts[i + 1]
        end = re.search(r"\n\s*HERE END", chunk)
        verse_text, colophon = chunk[:end.start()], chunk[end.start():]
        lines = [l[2:] if l.startswith("  ") else l for l in verse_text.strip("\n").split("\n")]
        fns = sorted({int(x) for x in re.findall(r"\[FN#(\d+)\]", verse_text)})
        chapters.append({
            "chapter": n,
            "text": "\n".join(lines).strip(),
            "colophon": " ".join(colophon.split()),
            "footnotes": [{"n": f, "text": footnotes[f]} for f in fns],
        })
    assert len(chapters) == 18, len(chapters)
    return {
        "schema_version": 1,
        "source": "en-arnold",
        "title": "The Song Celestial",
        "translator": "Sir Edwin Arnold",
        "first_published": 1885,
        "note": "Verse paraphrase without verse numbers; Arnold omits some verses (see footnotes). Use as a whole-chapter reading, not per verse.",
        "chapters": chapters,
    }


SOURCES = [
    {"id": "sa-gitasupersite", "title": "Bhagavad Gita Sanskrit text (Devanagari), Gita Supersite, IIT Kanpur, via the Hugging Face dump yashnbx/gita_supersite_dump",
     "licence": "Ancient text, public domain. Bengali script and IAST generated from it by this project (CC0)."},
    {"id": "corrected", "title": "Sanskrit corrected by this project after a cross-check with vedicscriptures/bhagavad-gita-data; see tools/dataset/build_dataset.py CORRECTIONS",
     "licence": "CC0"},
    {"id": "en-shashwat", "credit": "Shashwat translation (draft)", "title": "Shashwat's own English, written from the Sanskrit; draft pending scholar review. Source file: data/translations/en_shashwat.json",
     "licence": "Ours, CC0"},
    {"id": "hi-shashwat", "credit": "शाश्वत अनुवाद", "title": "Shashwat's own Hindi (Plain), written from the Sanskrit; draft pending scholar review. Source file: data/translations/hi_shashwat.json",
     "licence": "Ours, CC0"},
    {"id": "bn-shashwat", "credit": "শাশ্বত অনুবাদ", "title": "Shashwat's own Bengali (Plain, Kolkata style), written from the Sanskrit; draft pending scholar review. Source file: data/translations/bn_shashwat.json",
     "licence": "Ours, CC0"},
    {"id": "en-besant", "credit": "Annie Besant, 1922", "title": "Annie Besant, The Bhagavad-Gita, 4th edition (G. A. Natesan, Madras, 1922), transcribed on Wikisource",
     "licence": "Public domain (published 1922; Besant died 1933). Footnotes left out."},
    {"id": "en-arnold", "credit": "Edwin Arnold, 1885", "title": "Edwin Arnold, The Song Celestial (1885), Project Gutenberg eBook #2388", "licence": "Public domain (Arnold died 1904)"},
    {"id": "app-names", "title": "English, Hindi and Bengali chapter names written for this app", "licence": "CC0"},
]


def main():
    verses = build_verses()
    data = {
        "schema_version": 1,
        "sources": SOURCES,
        "chapters": [
            {
                "number": i + 1,
                "name_sa": sa,
                "name_iast": sanscript.transliterate(sa, sanscript.DEVANAGARI, sanscript.IAST),
                "name_bengali": bengali_name(sa),
                "name": {"en": en, "hi": CHAPTER_NAMES_HI_BN[i][0], "bn": CHAPTER_NAMES_HI_BN[i][1]},
                "verse_count": VERSE_COUNTS[i],
                "wisdom_count": sum(1 for v in verses if v["chapter"] == i + 1 and v["wisdom"]),
            }
            for i, (sa, en) in enumerate(CHAPTERS)
        ],
        "verses": verses,
    }
    (OUT / "gita.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", "utf-8")
    (OUT / "arnold.json").write_text(json.dumps(build_arnold(), ensure_ascii=False, indent=1) + "\n", "utf-8")
    print(f"wrote {len(verses)} verses")


if __name__ == "__main__":
    main()

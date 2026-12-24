#!/usr/bin/env python3
"""Write random paragraphs, with the levels and the order that other
implementations of the Unicode Bidirectional Algorithm give them.

    python generate.py 100000 > cases.txt

ICU answers for each line of each paragraph. It comes with Windows, and most
Linux systems have it as libicuuc. When python-bidi is installed, it answers
too, for each paragraph as one line: it cannot cut a paragraph into lines.

The characters are only those that this ICU knows, and to which it gives the
same type and the same bracket as the files in data/. The others are named on
standard error. python-bidi has its own data, often of another version of
Unicode, so it is asked only about paragraphs whose characters it treats like
older characters of the same type.

A line of the output has these fields, separated by semicolons:

- the code points of the paragraph, in hexadecimal;
- the level that was asked for: 0, 1, or - when the first letter tells;
- the level of the paragraph;
- the index after the last character of each line, from 0;
- the level of each character, after the rules for lines, or x: for the
  characters that rule X9 removes, and for a line that has only one direction,
  where ICU answers 0 or 1 and not the real level;
- the index of the characters from left to right, line after line, from 0,
  without those that rule X9 removes;
- the characters in the order in which python-bidi shows them, without those
  that rule X9 removes, or nothing when it was not asked.
"""

import argparse
import ctypes
import ctypes.util
import pathlib
import random
import re
import sys

DEFAULT_LEVEL = 0xFE
MIXED = 2  # UBIDI_MIXED
# The types in the order of the numbers of ICU.
TYPES = "L R EN ES ET AN CS B S WS ON LRE LRO AL RLE RLO PDF NSM BN FSI LRI RLI PDI".split()
REMOVED = {"LRE", "LRO", "RLE", "RLO", "PDF", "BN"}
DATA = max((pathlib.Path(__file__).resolve().parents[2] / "data").glob("[0-9]*"))


def fields_of(path):
    """Give the code points and the other fields of each line of data."""
    for line in (DATA / path).read_text(encoding="utf-8").splitlines():
        fields = [field.strip() for field in line.split("#")[0].split(";")]
        if len(fields) > 1:
            ends = [int(end, 16) for end in fields[0].split("..")]
            for code in range(ends[0], ends[-1] + 1):
                yield code, fields[1:]


class ICU:
    """The few functions of ICU that are needed, by ctypes."""

    def __init__(self):
        name = "icu.dll" if sys.platform == "win32" else ctypes.util.find_library("icuuc")
        if name is None:
            sys.exit("ICU was not found.")
        self.library = ctypes.CDLL(name)
        # The names of the functions end with the version, but not on Windows.
        version = re.search(r"\.so\.(\d+)", name)
        self.suffix = "_" + version.group(1) if version else ""
        self.function("ubidi_open").restype = ctypes.c_void_p
        self.function("ubidi_getLevels").restype = ctypes.POINTER(ctypes.c_ubyte)
        self.function("ubidi_getParaLevel").restype = ctypes.c_ubyte
        self.paragraph = ctypes.c_void_p(self.function("ubidi_open")())
        self.line = ctypes.c_void_p(self.function("ubidi_open")())

    def function(self, name):
        return getattr(self.library, name + self.suffix)

    def call(self, name, *arguments):
        error = ctypes.c_int(0)
        result = self.function(name)(*arguments, ctypes.byref(error))
        if error.value > 0:
            raise RuntimeError(f"{name}: error {error.value}")
        return result

    def versions(self):
        icu, unicode = (ctypes.c_ubyte * 4)(), (ctypes.c_ubyte * 4)()
        self.function("u_getVersion")(icu)
        self.function("u_getUnicodeVersion")(unicode)
        return ".".join(map(str, icu[:2])), ".".join(map(str, unicode[:3]))

    def type_of(self, code):
        return TYPES[self.function("u_charDirection")(code)]

    def characters(self):
        """Answer the characters that ICU and the files know in the same way, by
        type, the brackets, and the characters that differ."""
        types_here = {code: kind for code, (kind,) in fields_of("extracted/DerivedBidiClass.txt")}
        brackets_here = {code: int(fields[0], 16) for code, fields in fields_of("BidiBrackets.txt")}
        types, brackets, others = {}, [], []
        for code in range(0x110000):
            if 0xD800 <= code <= 0xDFFF or self.function("u_charType")(code) == 0:
                continue
            kind = self.type_of(code)
            bracket = self.function("u_getBidiPairedBracket")(code)
            if kind != types_here.get(code) or bracket != brackets_here.get(code, code):
                others.append(code)
                continue
            types.setdefault(kind, []).append(code)
            if bracket != code:
                brackets.append(code)
        return types, brackets, others

    def is_removed(self, character):
        return self.type_of(ord(character)) in REMOVED

    def resolve(self, text, level, ends):
        """Answer the level of the paragraph, the levels and the order."""
        units = text.encode("utf-16-le")
        # The index of the character for each unit that begins one, and None
        # for the second half of a pair.
        owners = []
        starts = []
        for index, character in enumerate(text):
            starts.append(len(owners))
            owners.append(index)
            if ord(character) > 0xFFFF:
                owners.append(None)
        starts.append(len(owners))
        buffer = ctypes.create_string_buffer(units + b"\0\0")
        size = len(owners)
        self.call("ubidi_setPara", self.paragraph, buffer, size, ctypes.c_ubyte(level), None)
        paragraph_level = self.function("ubidi_getParaLevel")(self.paragraph)
        levels, order, start = [], [], 0
        for end in ends:
            first, last = starts[start], starts[end]
            self.call("ubidi_setLine", self.paragraph, first, last, self.line)
            line_levels = self.call("ubidi_getLevels", self.line)
            is_mixed = self.function("ubidi_getDirection")(self.line) == MIXED
            levels += [
                line_levels[starts[i] - first] if is_mixed and not self.is_removed(text[i]) else "x"
                for i in range(start, end)
            ]
            visual = (ctypes.c_int32 * (last - first))()
            self.call("ubidi_getVisualMap", self.line, visual)
            owned = [owners[first + i] for i in visual]
            order += [i for i in owned if i is not None and not self.is_removed(text[i])]
            start = end
        return paragraph_level, levels, order


class PythonBidi:
    """python-bidi, and the characters that it does not know as the files do."""

    # An old character of each type, that every version of Unicode knows.
    KNOWN = {
        "L": "a", "R": "\u05d0", "AL": "\u0627", "EN": "1", "AN": "\u0661", "ES": "+", "ET": "$",
        "CS": ",", "NSM": "\u0300", "ON": "&", "WS": " ", "S": "\t", "LRI": "\u2066",
        "RLI": "\u2067", "FSI": "\u2068", "PDI": "\u2069",
    }  # fmt: skip
    # X is the character. These texts, with the direction of the paragraph, are
    # enough to tell each type from the others that change the order. Three
    # differences do not show: R and AL, ES and CS, and WS, ON and PDI.
    AROUND = [
        ("bX\u05d1", "L"), ("bX\u05d1", "R"), ("\u05d1X2", "L"), ("2X3\u05d1", "L"), ("\u05d1X2X3", "R"),
    ]  # fmt: skip

    def __init__(self, get_display, types):
        self.get_display = get_display
        self.unknown = set()
        for kind, codes in types.items():
            if kind in self.KNOWN:
                wanted = self.places_of(self.KNOWN[kind])
                self.unknown.update(code for code in codes if self.places_of(chr(code)) != wanted)
        # The characters around X are old ones, and hide the place of the X.
        self.unknown -= {ord(each) for text, _ in self.AROUND for each in text}
        for code, (other, side) in fields_of("BidiBrackets.txt"):
            if side == "o" and self.shown_pair(chr(code), chr(int(other, 16))) != self.shown_pair("(", ")"):
                self.unknown.update((code, int(other, 16)))

    def places_of(self, character):
        return [
            self.get_display(text.replace("X", character), base_dir=side).replace(character, "X")
            for text, side in self.AROUND
        ]

    def shown_pair(self, opening, closing):
        shown = self.get_display("a" + opening + "b\u05d0" + closing + "c", base_dir="R")
        return shown.replace(opening, "(").replace(closing, ")")

    def show(self, text, level):
        if any(ord(character) in self.unknown for character in text):
            return ""
        return self.get_display(text, base_dir={DEFAULT_LEVEL: None, 0: "L", 1: "R"}[level])


def random_text(types, brackets):
    """Mix some types, each as often as another, so that rare ones are not rare."""
    kinds = random.sample(sorted(types), random.randint(2, 8))
    pool = [types[kind] for kind in kinds]
    if random.random() < 0.5:
        # Few different brackets, so that there are pairs.
        some = random.sample(brackets, 1)
        some += [code for code in (0x28, 0x29, 0x5B, 0x5D) if code in brackets]
        pool += [some] * random.randint(1, 4)
    if random.random() < 0.3:
        # Many letters and spaces, as in a real text.
        pool += [[0x20], types["L"], types["R"], types["AL"]] * 3
    size = random.choice([3, 10, 30, 80, 200])
    return "".join(chr(random.choice(random.choice(pool))) for _ in range(random.randint(1, size)))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("count", type=int)
    parser.add_argument("--seed", type=int, default=18)
    options = parser.parse_args()
    random.seed(options.seed)
    try:
        from bidi import get_display
    except ImportError:
        get_display = None
    icu = ICU()
    print("ICU %s with Unicode %s" % icu.versions(), "and python-bidi" if get_display else "", file=sys.stderr)
    types, brackets, others = icu.characters()
    print("Left out:", " ".join("%X" % code for code in others) or "none", file=sys.stderr)
    types.pop("B")
    python_bidi = PythonBidi(get_display, types) if get_display else None
    if python_bidi:
        print("Not known to python-bidi:", len(python_bidi.unknown), "characters", file=sys.stderr)
    sys.stdout.reconfigure(newline="\n")
    for _ in range(options.count):
        text = random_text(types, brackets)
        asked = random.choice([DEFAULT_LEVEL, 0, 1])
        cuts = random.sample(range(1, len(text)), min(len(text) - 1, random.randint(0, 4)))
        ends = sorted(cuts) + [len(text)]
        level, levels, order = icu.resolve(text, asked, ends)
        shown = python_bidi.show(text, asked) if python_bidi else ""
        print(
            " ".join("%X" % ord(each) for each in text),
            "-" if asked == DEFAULT_LEVEL else asked,
            level,
            " ".join(map(str, ends)),
            " ".join(map(str, levels)),
            " ".join(map(str, order)),
            " ".join("%X" % ord(each) for each in shown if not icu.is_removed(each)),
            sep=";",
        )


if __name__ == "__main__":
    main()

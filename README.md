# Bidi

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/Pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-bidi/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-bidi/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Arabic and Hebrew are read from right to left, but the numbers and the English
words in them are read from left to right. Bidi tells in which order the
characters of such a text are shown.

It is the [Unicode Bidirectional Algorithm](https://www.unicode.org/reports/tr9/)
(UAX #9) at Unicode 18.0.0, for Pharo, and passes every case of the two official
test files. It is written in Pharo only, and needs no network and no data file.

![An English sentence with an Arabic title. The selection is one piece of the string and two pieces on the screen. Below, the same sentence with its direction marks shown.](docs/images/view.png)

## Example

```smalltalk
| paragraph line |
paragraph := BidiParagraph on: 'The title is مدخل إلى C++ in Arabic.'.
line := paragraph lineFrom: 1 to: 36.
line runs size. "3"
line runs second isRightToLeft. "true"
line visualIndexOf: 14. "21"
(line visualRangesFrom: 10 to: 18) size. "2"
line visualString. "'The title is ىلإ لخدم C++ in Arabic.'"
```

The Arabic part begins at place 14 of the string, and its first letter is shown
at place 21 of the line. A selection from 10 to 18 has two pieces on the screen.
`visualString` is for a program that knows nothing of directions, such as many
terminals.

It also finds the invisible marks that make source code look different from what
it does, as in ["Trojan Source"](https://trojansource.codes/):

```smalltalk
| mark |
mark := 16r202E asCharacter asString.
(BidiCode on: 'open "' , mark , ' ." ^ false') problems first description. "'RLO changes the order of the text after its comment'"
```

`BidiCode problemsInSystem` checks all the code of the image.

## Load

```smalltalk
Metacello new
	baseline: 'Bidi';
	repository: 'github://Gabriel-Darbord/pharo-bidi:main/src';
	load
```

The group `Core` has only the algorithm. The default group adds the check of
Pharo code, a small view, and panes in the inspector. The group `Wrapping` cuts
lines by the rules of Unicode, and loads
[pharo-unicode-segmentation](https://github.com/Gabriel-Darbord/pharo-unicode-segmentation).

## What it does not cover

- It does not change the tools of Pharo. They still show Arabic and Hebrew in
  the wrong order: see [what is missing](docs/drawing.md#what-is-missing-in-pharo).
- It does not join Arabic letters. This is the work of a shaping engine, such as
  HarfBuzz: see [how to use one with this library](docs/drawing.md#with-harfbuzz).
- The view shows a text. It does not edit it.
- It finds invisible characters, but not letters that look like other letters.
- Text that is written from top to bottom is not covered.

## Documentation

- [How such text works](docs/introduction.md): for those who read no such script
- [Using the library](docs/usage.md): paragraphs, lines, places, terminals, names
  inside a message
- [In a text editor](docs/editor.md): caret, selection, clicks, keys
- [Drawing](docs/drawing.md): runs, mirrored characters, fonts, HarfBuzz, and
  what is missing in Pharo
- [Safe text](docs/safe-text.md): marks that hide what code does
- [Unicode data](docs/unicode-data.md): the files, the size, and how to move to
  another Unicode version
- [Speed](docs/performance.md): measures, and how to repeat them
- [Tests](docs/testing.md): the official files, and the comparisons with ICU,
  python-bidi and a browser
- [Changelog](CHANGELOG.md)

## See also

[Cuis-Smalltalk-BidiText](https://github.com/drdavidf/Cuis-Smalltalk-BidiText)
is for Cuis, and has an editor for such text. [Its ways and those of this
library](docs/editor.md#how-cuis-does-it) are not all the same.

## Licence

The code is under the [MIT licence](LICENSE). The files in `data/18.0.0` and the
tables made from them are data of Unicode, Inc., under the
[Unicode License V3](data/LICENSE.txt). The examples in `data/trojan-source` are
those of Nicholas Boucher, under
[their own MIT licence](data/trojan-source/LICENSE).

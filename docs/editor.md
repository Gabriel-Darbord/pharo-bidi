# In a text editor

This page shows what an editor needs, and which message answers it. `BidiMorph`
and `BidiTextLayout`, in the package `Bidi-View`, are a small example that does
all of it but the typing.

The string stays in the order in which it was typed. Only what goes to the
screen, or comes from it, needs this library.

## The model

For each paragraph, keep a `BidiParagraph` and its lines. When the text changes,
make a new `BidiParagraph` for the paragraph that changed: the others are not
concerned. A paragraph with English text only costs almost nothing. When only
the width changes, keep the paragraphs and cut the lines again.

```smalltalk
| text |
text := BidiText on: BidiSamples hebrewArticle , String cr , BidiSamples titleInArabic.
text paragraphs collect: [ :each | each linesEndingAt: #(  ) ]
```

When a line feed ends the text, an editor shows an empty line after it, and the
caret goes there after Enter. For UAX #9 nothing comes after that line feed, so
`paragraphs` does not have the empty line. `paragraphsForEditor` has it, and
`BidiTextLayout` uses it:

```smalltalk
| text |
text := BidiText on: 'abc' , String lf.
text paragraphs size. "1"
text paragraphsForEditor size. "2"
```

The direction of an empty paragraph is from left to right, unless you give a
level to `BidiText class>>on:level:`.

## The caret

A caret is between two characters. Where the direction changes, one place in the
string has two places on the screen. In `The title is مدخل`, the caret at the end
of `is ` is before the letter `م` in the string. On the screen it can be after
the space, or at the right end of the Arabic word, where the `م` is.

```smalltalk
| line |
line := (BidiParagraph on: BidiSamples titleInArabic) line.
(line caretsAt: 5) size. "1"
(line caretsAt: 14) size. "2"
(line caretsAt: 14) collect: [ :each | each visualIndex ]. "#(14 22)"
```

- `caretAt:` answers one caret. It chooses the one in the text around, which has
  the lower level.
- `caretsAt:` answers one or two. An editor can draw the second one paler: typed
  text goes to one or to the other, by its own direction.
- `visualIndex` says that the caret is at the left edge of the character shown
  there. After the last character it is one more than the size of the line.

## The keys left and right

`left` and `right` answer the next caret on the screen, or nil at the end of the
line. In a Hebrew word, `left` goes forward in the string:

```smalltalk
| line caret |
line := (BidiParagraph on: BidiSamples hebrewArticle) line.
caret := line firstCaret.
caret right. "nil"
caret left index. "2"
```

Each press moves the caret on the screen, and none is lost where the direction
changes. An editor can also move by the string: the next caret is then
`caretAt: caret index + 1`. The keys then go against their arrow in a word of the
other direction.

At the left end of a line, go to the next line when the paragraph is from right
to left, and to the line before when it is from left to right. See
`BidiTextLayout>>caretLeftOf:`.

`firstCaret` and `lastCaret` are for Home and End. `leftmostCaret` and
`rightmostCaret` are the ends on the screen.

A line feed is a character of the line that it ends. The last caret is before
it, so text that is typed after End stays on the line. The place after the line
feed is the beginning of the next line:

```smalltalk
| lines |
lines := (BidiText on: 'abc' , String lf , 'def') paragraphs collect: [ :each | each line ].
lines first lastCaret index. "4"
lines last firstCaret index. "5"
```

When a line is cut after a space, `lastCaret` is after the space. This is the
same place in the string as the beginning of the next line, but another place on
the screen.

The caret does not stop between a letter and a mark that sits on it. For emoji
and other characters made of several code points, load the group `Wrapping` and
send `stopCaretsAtGraphemes` to the paragraph, or give a block to `caretStops:`.

## A selection

A selection is one piece of the string. On the screen it can have several pieces,
with text between them that is not selected.

```smalltalk
| line |
line := (BidiParagraph on: BidiSamples titleInArabic) line.
line visualRangesFrom: 10 to: 18. "{(10 to: 13). (17 to: 21)}"
```

The answer holds visual indexes. With the left edge of each character on the
line, each range is one rectangle. `BidiTextLayout>>rectanglesFrom:to:` does it
for all the lines.

## A click

Find the character under the pointer, by its visual index, and whether the
pointer is on its right half. Then ask for the caret:

```smalltalk
| line |
line := (BidiParagraph on: BidiSamples titleInArabic) line.
(line caretAtVisualIndex: 21 onRight: true) index. "14"
(line caretAtVisualIndex: 21 onRight: false) index. "15"
```

## Typing and deleting

Text goes into the string at `caret index`. The key Backspace removes the
character before this index in the string, which can be at the right of the caret
on the screen. This is what people who write these languages expect.

Bold, colour and other attributes belong to places in the string, so they need no
change. When you draw, cut each run where an attribute changes, and keep the
pieces of a run from right to left in the opposite order.

## How Cuis does it

[Cuis-Smalltalk-BidiText](https://github.com/drdavidf/Cuis-Smalltalk-BidiText)
has an editor that works. It answers the rectangles of a selection from its
lines, as this library does with ranges. Two things are different:

- its keys left and right move by one place in the string, in the direction of
  the paragraph. Here they move on the screen.
- it shows one caret. Here you can ask for both.

It also does not have the rules of UAX #9 one by one: it cuts a line into zones
of one direction by its own rules.

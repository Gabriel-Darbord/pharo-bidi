# Using the library

All places are those of the string, from 1. A string is never changed.

## A paragraph

```smalltalk
| paragraph |
paragraph := BidiParagraph on: BidiSamples titleInArabic.
paragraph level. "0"
paragraph isRightToLeft. "false"
paragraph levels size. "36"
paragraph levelAt: 14. "1"
```

`on:` takes the direction from the first letter. When you know the direction,
say it. This Hebrew sentence begins with an English name:

```smalltalk
| paragraph |
paragraph := BidiParagraph on: BidiSamples hebrewWithEnglish.
paragraph isRightToLeft. "false"
paragraph := BidiParagraph rightToLeftOn: BidiSamples hebrewWithEnglish.
paragraph isRightToLeft. "true"
```

`on:defaultLevel:` gives a level only for a paragraph that has no letter, such
as a number alone.

## A text with several paragraphs

`BidiParagraph` takes one paragraph. `BidiText` cuts a string at its line ends,
and each paragraph has its own direction:

```smalltalk
| text |
text := BidiText on: 'one' , String cr , BidiSamples hebrewArticle.
text paragraphs size. "2"
text paragraphs second start. "5"
text paragraphs second isRightToLeft. "true"
(text paragraphAt: 2) stop. "4"
```

## Lines

First find where to cut, then ask for the lines. The order belongs to a line,
and a line is not a piece of the order of the paragraph.

```smalltalk
| paragraph lines |
paragraph := BidiParagraph on: BidiSamples hebrewArticle.
lines := paragraph linesEndingAt: #( 56 113 ).
lines size. "3"
lines first visualIndexOf: 1. "56"
paragraph line visualIndexOf: 1. "126"
```

`lineFrom:to:` answers one line, and `line` the whole paragraph as one line.
You find the places to cut with your font. The package `Bidi-Wrapping`, in the
group `Wrapping`, does it by the rules of
[UAX #14](https://www.unicode.org/reports/tr14/). It takes a width and a block
that measures a string. Here the width is a number of characters:

```smalltalk
| paragraph |
paragraph := BidiParagraph on: BidiSamples hebrewArticle.
paragraph linesOfWidth: 60 measuredBy: [ :text | text size ].
paragraph placesToCutForWidth: 60 measuredBy: [ :text | text size ]
```

## From place to place

```smalltalk
| line |
line := (BidiParagraph on: BidiSamples titleInArabic) line.
line visualIndexOf: 14. "21"
line stringIndexAt: 21. "14"
line visualRangesFrom: 10 to: 18. "{(10 to: 13). (17 to: 21)}"
```

Each character of a line has one visual index, also one that is not drawn.
`visualOrder` answers the places in the string, from left to right on the line.

## Runs

```smalltalk
| runs |
runs := (BidiParagraph on: BidiSamples titleInArabic) line runs.
runs collect: [ :each | each start ]. "#(1 14 22)"
runs collect: [ :each | each level ]. "#(0 1 0)"
```

The runs are in the order in which they are shown. [Drawing](drawing.md) says
what to do with them.

## A terminal, a log, a program without directions

Some programs put the characters of a string one after the other from left to
right, such as many terminals, and Pharo itself. For them, `visualString`
answers the text in the order of the screen. It mirrors the brackets and leaves
out the marks:

```smalltalk
| hebrew |
hebrew := String withAll: (#( 16r5D0 16r5D1 ) collect: [ :each | each asCharacter ]).
(BidiText on: hebrew , ' (12)') visualString = ('(12) ' , hebrew reversed). "true"
```

Three warnings:

- Use it only at the very end, to show the text. It is no longer the text: do not
  keep it, search it or send it to somebody.
- Cut the text into lines first, and ask each line.
- Some terminals know the algorithm. They would reverse the text again, so give
  them the string as it is.

The Arabic letters do not join by this: that is for the font and the program
that draws.

## A name inside a message

A name that a user wrote can change the order of the text around it. Put it
between two marks, and it cannot:

```smalltalk
| name |
name := BidiText isolate: BidiSamples hebrewArticle.
name size. "128"
(BidiParagraph on: name , ' (3 comments)') visualIndexOf: 131. "131"
```

This is for programs that know the algorithm, such as a browser. In HTML, the
element `<bdi>` does the same. When the direction is known, use
`isolateLeftToRight:`, for a path or a piece of code, or `isolateRightToLeft:`.
A mark inside the name that has no end cannot reach the text after it.

## In the inspector

Inspect a `BidiParagraph`. The pane "Text" is the view. The pane "Levels" has a
line for each character: its type, its level, the rule that gave this level, and
what each rule changed. A `BidiText` has only the pane "Text", and a `BidiLine`
only the pane "Levels". The names of the rules are those of [UAX #9](https://www.unicode.org/reports/tr9/), and each one is
also the name of a method, such as `ruleW4` in `BidiIsolatingRunSequence`.

![The levels of a paragraph](images/levels.png)

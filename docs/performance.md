# Speed

The time for a paragraph grows with its length, also with the deepest nesting and
with many brackets. A test checks it: a text that is four times as long may not
take the time of its square.

`BidiBenchmark` measures, and answers this table:

```smalltalk
BidiBenchmark new run
```

The column "Pharo draws it" is the time for the same characters, 100 on a line,
with `drawString:at:font:color:` and Arial. Pharo 14 on Windows 11, a desktop
computer, December 2026, with other programs at work:

| Text | Levels (ms) | Order on a line, as a string (ms) | Pharo draws it (ms) |
| --- | ---: | ---: | ---: |
| A million characters, English | 35 | 75 | 4083 |
| A million characters, Hebrew | 262 | 542 | 4428 |
| A million characters, both and numbers | 364 | 599 | 4032 |
| A million characters, isolates 125 deep | 989 | 2654 | 4435 |
| A million characters, brackets in brackets | 1026 | 1243 | 4960 |
| A screen, English | 0.1 | 0.4 | 26 |
| A screen, Arabic, Hebrew and English | 1.9 | 5.1 | 22 |

The second column includes the first. A screen is 50 lines of 100 characters,
each line a paragraph.

## Why English text is quick

A paragraph from left to right needs no rule when it has no character from right to
left, no Arabic number and no mark that begins an embedding or an isolate: all
its levels are 0. `BidiParagraph` finds this out in one pass over the characters,
and makes no list of levels before somebody asks. A string that has one byte for
each character cannot hold such a character, so it is not even read.

## Why long paragraphs are quick

- Each rule goes over the paragraph once. A rule that must know what comes later
  keeps it from its pass, and does not look again.
- The direction of all the isolates that ask for it, rule X5c, is found in one
  pass for the whole paragraph.
- The stack of open brackets has 63 places, as definition BD16 of UAX #9 says.
- To find a place on the line, a line searches its runs by halves. It keeps no
  list of places.

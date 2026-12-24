# Drawing

## Runs

A run is a part of a line with one direction. `runs` answers them in the order in
which they are shown, from left to right. Draw one after the other, each at the
right of the one before:

```smalltalk
| line |
line := (BidiParagraph on: BidiSamples titleInArabic) line.
line runs collect: [ :run | run isRightToLeft ]. "#(false true false)"
line runs second string size. "8"
```

There are two ways to draw a run:

- **With a shaping engine**, such as HarfBuzz. Give it `string` and the
  direction. It turns the characters around, mirrors the brackets and joins the
  letters. Do not give it the text in the order of the screen: it would do the
  work twice, and join nothing.
- **Character by character**, as Pharo does. Go through `visualCharactersDo:`,
  or draw `visualString`. The brackets are mirrored, and the characters that are
  not drawn are left out. The Arabic letters are in the right order, but not
  joined.

## Mirrored characters

```smalltalk
| characters |
characters := BidiCharacters current.
characters mirrorOf: $(. "$)"
characters isMirrored: 16r222B asCharacter. "true"
characters mirrorOf: 16r222B asCharacter. "nil"
```

The integral sign is mirrored too, but no other character looks like its mirror.
Only a font has the glyph.

## Characters that are not drawn

Direction marks and other invisible characters have a place on the line, so that
places can be counted, but no width: `BidiParagraph>>isHidden:` tells which they
are. A font may draw a box for them. Leave them out.

## With HarfBuzz

[Alexandrie](https://github.com/pharo-graphics/Alexandrie) binds HarfBuzz for
Pharo. We tried it on Pharo 14 on Windows at the commit `af5131268a12`, with the
runs of this library and the font Arial. The pictures come from there. The order
is right, the letters are joined and the brackets are mirrored:

![Five texts drawn by HarfBuzz](images/harfbuzz.png)

This is the part that draws a line. `face` is an `AeFTFace`, and `context` an
`AeCairoContext` with its font and its size:

```
line runs do: [ :run |
	buffer := AeHbBuffer new
		direction: (run isRightToLeft
			ifTrue: [ AeHbDirection rightToLeft ]
			ifFalse: [ AeHbDirection leftToRight ]);
		clusterLevel: AeHbBufferClusterLevel recommended;
		addString: run string;
		guessSegmentProperties;
		yourself.
	glyphs := buffer cairoGlyphArrayForFace: face size: size.
	context saveState; translateByX: x y: y; showGlyphs: glyphs; restoreState.
	positions := AeHbGlyphPositionArray
		fromHandle: (buffer glyphPositionsWritingSizeInto: ExternalAddress null)
		size: buffer length.
	1 to: buffer length do: [ :each | x := x + (positions at: each) xAdvanceFrom26Dot6 ] ]
```

What Alexandrie does not have yet:

- **One message for this.** `AeHbBuffer class>>defaultCairoGlyphArrayFor:face:size:`
  always says left to right, Latin and English. It should take a direction.
- **The width of the glyphs.** The positions have it, and each user must add them
  up.
- **Runs of one script.** HarfBuzz wants one direction and one script.
  `guessSegmentProperties` takes the script of the first letter for the whole
  run. A run with Hebrew and Arabic must be cut again between them, by the
  property Script of Unicode. No library for Pharo that we know does it.
- **From a glyph to a place in the string.** HarfBuzz gives each glyph a cluster,
  which Alexandrie counts in bytes of UTF-8. An editor needs the place in the
  Pharo string. It also needs to divide a glyph that stands for two letters, such
  as the Arabic lam with alef.
- **Another font for the letters that a font does not have.**

## What is missing in Pharo

These things would have to change before Arabic and Hebrew are right in every
tool:

- **Fonts.** The fonts in the image have no Arabic and no Hebrew letters. Those
  of the system can be used, after `FreeTypeFontProvider current
  updateFromSystem`.
- **Strings on a canvas.** `Canvas>>drawString:at:font:color:` draws one
  character after the other. Labels, lists, tables and menus use it. A line of
  them can be corrected with `visualString`, without joined letters.
- **The text of the editors.** `RubDisplayScanner`, `RubCompositionScanner` and
  `RubCharacterBlockScanner` walk through a line from left to right as they walk
  through the string. They draw, cut lines and find the character for a click.
  All three would have to walk through runs.
- **The keys of the editors.** `RubMoveLeftAction` goes back by one in the string,
  whatever the direction.
- **The side of a paragraph.** A paragraph from right to left begins at the right
  side. Pharo has a text alignment, but nothing that chooses it by the text.
- **A shaping engine for these tools.** The fonts of Morphic draw one glyph for
  each character. Bloc and Alexandrie are the way to joined letters.

`BidiMorph` shows how much can be done with what Pharo has today:

```smalltalk
(BidiMorph on: BidiSamples titleInArabic) openInWindowLabeled: 'Arabic in English'
```

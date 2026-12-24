Extension { #name : 'BidiParagraph' }

{ #category : '*Bidi-Wrapping' }
BidiParagraph >> linesOfWidth: aNumber measuredBy: aBlock [
	"Answer the lines, cut where UAX #14 allows it. The block takes a string and answers its width, in the unit of the number."

	^ self linesEndingAt: (self placesToCutForWidth: aNumber measuredBy: aBlock)
]

{ #category : '*Bidi-Wrapping' }
BidiParagraph >> placesToCutForWidth: aNumber measuredBy: aBlock [
	"Answer the places after which to cut, for `linesEndingAt:`."

	| intervals |
	intervals := (UnicodeLines on: (string copyFrom: start to: stop)) wrapIntervalsTo: aNumber measuredBy: aBlock.
	^ (1 to: intervals size - 1) collect: [ :each | (intervals at: each) last + start - 1 ]
]

{ #category : '*Bidi-Wrapping' }
BidiParagraph >> stopCaretsAtGraphemes [
	"The caret does not stop inside what a reader sees as one character, such as an emoji of several code points."

	| graphemes |
	graphemes := UnicodeGraphemes on: string.
	self caretStops: [ :index | graphemes isBoundary: index ]
]

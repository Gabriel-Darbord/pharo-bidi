"
I put a text into lines of a width, with a font of Pharo, and I know where everything is, in points from the top left corner: characters, carets, the rectangles of a selection, and the caret for a click.

```smalltalk
| layout |
layout := BidiTextLayout on: 'one two three' font: StandardFonts defaultFont width: 500.
layout lines size. ""1""
(layout rectanglesFrom: 1 to: 3) size. ""1""
```

I am an example of what an editor does with a `BidiLine`, small enough to read. I draw character by character, without a shaping engine: the Arabic letters are in the right order, but they do not join.

I cut lines at spaces. For all the other rules, give a block to `cutLinesWith:`. It takes a paragraph and answers the places after which to cut. The package Bidi-Wrapping has one.
"
Class {
	#name : 'BidiTextLayout',
	#superclass : 'Object',
	#instVars : [
		'text',
		'font',
		'width',
		'lines',
		'cutBlock',
		'showsMarks'
	],
	#category : 'Bidi-View-View',
	#package : 'Bidi-View',
	#tag : 'View'
}

{ #category : 'instance creation' }
BidiTextLayout class >> on: aString font: aFont width: anInteger [

	^ self onText: (BidiText on: aString) font: aFont width: anInteger
]

{ #category : 'instance creation' }
BidiTextLayout class >> onText: aBidiText font: aFont width: anInteger [

	^ self new setText: aBidiText font: aFont width: anInteger
]

{ #category : 'moving' }
BidiTextLayout >> caretAbove: aCaret [

	^ (self lineBefore: aCaret) ifNotNil: [ :previous | previous caretAtX: (self rectangleOfCaret: aCaret) left ]
]

{ #category : 'places' }
BidiTextLayout >> caretAt: aPoint [
	"Answer the caret for a click."

	^ (self lineAtY: aPoint y) caretAtX: aPoint x
]

{ #category : 'moving' }
BidiTextLayout >> caretBelow: aCaret [

	^ (self lineAfter: aCaret) ifNotNil: [ :next | next caretAtX: (self rectangleOfCaret: aCaret) left ]
]

{ #category : 'moving' }
BidiTextLayout >> caretLeftOf: aCaret [
	"Answer the next caret to the left. At the left end of a line, it is on the line before when the paragraph is from left to right, and on the line after when it is from right to left. Answer nil at the end of the text."

	^ aCaret left ifNil: [
			  aCaret line paragraph isRightToLeft
				  ifTrue: [ (self lineAfter: aCaret) ifNotNil: [ :next | next line firstCaret ] ]
				  ifFalse: [ (self lineBefore: aCaret) ifNotNil: [ :previous | previous line lastCaret ] ] ]
]

{ #category : 'moving' }
BidiTextLayout >> caretRightOf: aCaret [

	^ aCaret right ifNil: [
			  aCaret line paragraph isRightToLeft
				  ifTrue: [ (self lineBefore: aCaret) ifNotNil: [ :previous | previous line lastCaret ] ]
				  ifFalse: [ (self lineAfter: aCaret) ifNotNil: [ :next | next line firstCaret ] ] ]
]

{ #category : 'private' }
BidiTextLayout >> cutAtSpaces: aParagraph [
	"Cut after the last space before the right side. A word that is too long for a line is cut in itself. The width of a character does not depend on its place, so the logical order is enough here."

	| used lineEnd lastSpace |
	used := 0.
	lineEnd := aParagraph start - 1.
	lastSpace := nil.
	^ Array streamContents: [ :ends |
			  aParagraph start to: aParagraph endOfText do: [ :index |
					  used := used + (self widthOfCharacterAt: index in: aParagraph).
					  (aParagraph string at: index) = Character space
						  ifTrue: [ lastSpace := index ]
						  ifFalse: [
								  (used > width and: [ index > (lineEnd + 1) ]) ifTrue: [
										  lineEnd := lastSpace ifNil: [ index - 1 ].
										  ends nextPut: lineEnd.
										  lastSpace := nil.
										  used := (lineEnd + 1 to: index) inject: 0 into: [ :sum :each | sum + (self widthOfCharacterAt: each in: aParagraph) ] ] ] ] ]
]

{ #category : 'accessing' }
BidiTextLayout >> cutLinesWith: aBlock [
	"The block takes a `BidiParagraph` and answers the places after which to cut it into lines, in order."

	cutBlock := aBlock.
	lines := nil
]

{ #category : 'drawing' }
BidiTextLayout >> drawOn: aCanvas at: aPoint color: aColor [

	self lines do: [ :each | each drawOn: aCanvas at: aPoint color: aColor ]
]

{ #category : 'accessing' }
BidiTextLayout >> font [

	^ font
]

{ #category : 'accessing' }
BidiTextLayout >> height [

	^ self lines size * self lineHeight
]

{ #category : 'initialization' }
BidiTextLayout >> initialize [

	super initialize.
	showsMarks := false.
	cutBlock := [ :paragraph | self cutAtSpaces: paragraph ]
]

{ #category : 'accessing' }
BidiTextLayout >> labelFont [

	^ LogicalFont familyName: font familyName pointSize: (font pointSize * 0.5) rounded
]

{ #category : 'accessing' }
BidiTextLayout >> labelOfCharacterAt: index in: aParagraph [
	"Answer the name to draw for an invisible character, or nil."

	(showsMarks and: [ aParagraph isHidden: index ]) ifFalse: [ ^ nil ].
	^ (BidiMarkFinder on: aParagraph string from: index to: index) marks ifEmpty: [ nil ] ifNotEmpty: [ :marks | marks first name ]
]

{ #category : 'moving' }
BidiTextLayout >> lineAfter: aCaret [

	^ self lines at: (self lines indexOf: (self lineOfCaret: aCaret)) + 1 ifAbsent: [ nil ]
]

{ #category : 'places' }
BidiTextLayout >> lineAtIndex: index [
	"Answer the line for a place in the string. A place where a line was cut belongs to the next line."

	^ self lines detect: [ :each | index <= each line stop ] ifNone: [ self lines last ]
]

{ #category : 'places' }
BidiTextLayout >> lineAtY: y [

	^ self lines at: (y // self lineHeight + 1 min: self lines size max: 1)
]

{ #category : 'moving' }
BidiTextLayout >> lineBefore: aCaret [

	^ self lines at: (self lines indexOf: (self lineOfCaret: aCaret)) - 1 ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BidiTextLayout >> lineHeight [

	^ font height
]

{ #category : 'places' }
BidiTextLayout >> lineOfCaret: aCaret [

	^ self lines detect: [ :each | each line == aCaret line ]
]

{ #category : 'accessing' }
BidiTextLayout >> lines [

	^ lines ifNil: [ lines := self makeLines ]
]

{ #category : 'private' }
BidiTextLayout >> makeLines [

	| top |
	top := 0.
	^ Array streamContents: [ :stream |
			  text paragraphs do: [ :paragraph |
					  (paragraph linesEndingAt: (cutBlock value: paragraph)) do: [ :line |
							  stream nextPut: (BidiLineLayout on: line in: self top: top).
							  top := top + self lineHeight ] ] ]
]

{ #category : 'places' }
BidiTextLayout >> rectangleOfCaret: aCaret [

	^ (self lineOfCaret: aCaret) rectangleOfCaret: aCaret
]

{ #category : 'places' }
BidiTextLayout >> rectanglesFrom: first to: last [
	"Answer the rectangles of a selection from the character at `first` to the one at `last`."

	^ self lines flatCollect: [ :each | each rectanglesFrom: first to: last ] as: Array
]

{ #category : 'initialization' }
BidiTextLayout >> setText: aBidiText font: aFont width: anInteger [

	text := aBidiText.
	font := aFont.
	width := anInteger
]

{ #category : 'accessing' }
BidiTextLayout >> showsMarks [

	^ showsMarks
]

{ #category : 'accessing' }
BidiTextLayout >> showsMarks: aBoolean [
	"Show the name of each invisible character at its place. The marks keep their effect."

	showsMarks := aBoolean.
	lines := nil
]

{ #category : 'accessing' }
BidiTextLayout >> text [

	^ text
]

{ #category : 'accessing' }
BidiTextLayout >> width [

	^ width
]

{ #category : 'accessing' }
BidiTextLayout >> width: anInteger [
	"Cut the text again, into lines of this width."

	width := anInteger.
	lines := nil
]

{ #category : 'accessing' }
BidiTextLayout >> widthOfCharacterAt: index in: aParagraph [

	(aParagraph isHidden: index) ifTrue: [
		^ (self labelOfCharacterAt: index in: aParagraph) ifNil: [ 0 ] ifNotNil: [ :label | (self labelFont widthOfString: label) + 4 ] ].
	^ font widthOf: (aParagraph string at: index)
]

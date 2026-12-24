"
I test where a `BidiTextLayout` puts characters, carets and selections. The font of Pharo has no Hebrew letters, but it gives a width to each character, and the tests need no more.
"
Class {
	#name : 'BidiTextLayoutTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-View',
	#package : 'Bidi-Tests',
	#tag : 'View'
}

{ #category : 'helpers' }
BidiTextLayoutTest >> layoutOf: aString width: anInteger [

	^ BidiTextLayout on: aString font: StandardFonts defaultFont width: anInteger
]

{ #category : 'helpers' }
BidiTextLayoutTest >> placesFrom: aCaret in: aLayout with: aSelector [
	"Answer the places in the string where the caret goes when the key is pressed again and again."

	| caret |
	caret := aCaret.
	^ Array streamContents: [ :stream |
			  [ caret isNotNil ] whileTrue: [
					  stream nextPut: caret index.
					  caret := aLayout perform: aSelector with: caret ] ]
]

{ #category : 'tests' }
BidiTextLayoutTest >> testCaretGoesOverALineFeed [
	"Each press goes to another place, over the end of the line too, and all places are reached."

	| layout hebrew |
	hebrew := BidiSamples hebrewArticle first: 3.
	layout := self layoutOf: 'abc' , String lf , 'def' width: 1000.
	self assert: (self placesFrom: layout lines last line lastCaret in: layout with: #caretLeftOf:) equals: #( 8 7 6 5 4 3 2 1 ).
	self assert: (self placesFrom: layout lines first line firstCaret in: layout with: #caretRightOf:) equals: #( 1 2 3 4 5 6 7 8 ).
	layout := self layoutOf: 'abc' , String crlf , 'def' width: 1000.
	self assert: (self placesFrom: layout lines last line firstCaret in: layout with: #caretLeftOf:) equals: #( 6 4 3 2 1 ).
	layout := self layoutOf: hebrew , String lf , hebrew width: 1000.
	self assert: (self placesFrom: layout lines last line lastCaret in: layout with: #caretRightOf:) equals: #( 8 7 6 5 4 3 2 1 ).
	self assert: (self placesFrom: layout lines first line firstCaret in: layout with: #caretLeftOf:) equals: #( 1 2 3 4 5 6 7 8 )
]

{ #category : 'tests' }
BidiTextLayoutTest >> testCaretGoesOverAllLines [
	"Left again and again goes over every line, and stops at the end of the text."

	| layout caret next lines |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	caret := layout lines first line firstCaret.
	lines := Set with: caret line start.
	[ (next := layout caretLeftOf: caret) isNil or: [ next = caret ] ] whileFalse: [
			caret := next.
			lines add: caret line start ].
	self assert: lines size equals: layout lines size.
	self assert: caret index equals: layout text string size + 1
]

{ #category : 'tests' }
BidiTextLayoutTest >> testCaretThereAndBack [
	"The place of each caret on the screen leads back to a caret at the same place on the screen."

	| layout |
	layout := self layoutOf: BidiSamples titleInArabic width: 200.
	layout lines do: [ :each |
			each line start to: each line stop do: [ :place |
					| rectangle again |
					rectangle := layout rectangleOfCaret: (each line caretAt: place).
					again := layout caretAt: rectangle center.
					self assert: (layout rectangleOfCaret: again) equals: rectangle ] ]
]

{ #category : 'tests' }
BidiTextLayoutTest >> testCaretUpAndDown [

	| layout caret below |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	caret := layout lines first line caretAt: 5.
	below := layout caretBelow: caret.
	self assert: below line start equals: layout lines second line start.
	self assert: (layout caretAbove: below) line start equals: 1.
	self assert: (layout caretAbove: caret) isNil
]

{ #category : 'tests' }
BidiTextLayoutTest >> testClickAfterTheEndOfALine [

	| layout |
	layout := self layoutOf: 'abc' , String lf , 'def' width: 1000.
	self assert: (layout caretAt: 400 @ 2) index equals: 4.
	self assert: (layout caretAt: 400 @ (layout lineHeight + 2)) index equals: 8
]

{ #category : 'tests' }
BidiTextLayoutTest >> testCutLinesWith [

	| layout |
	layout := self layoutOf: 'one two three' width: 1000.
	self assert: layout lines size equals: 1.
	layout cutLinesWith: [ :paragraph | #( 4 8 ) ].
	self assert: (layout lines collect: [ :each | each line string ]) equals: #( 'one ' 'two ' 'three' )
]

{ #category : 'tests' }
BidiTextLayoutTest >> testEmptyText [

	| layout |
	layout := self layoutOf: '' width: 100.
	self assertEmpty: (layout rectanglesFrom: 1 to: 0).
	self assert: layout lines size equals: 1.
	self assert: (layout caretAt: 50 @ 5) index equals: 1
]

{ #category : 'tests' }
BidiTextLayoutTest >> testLineAfterTheLastLineFeed [
	"After Enter at the end of the text, the caret is on a new line that is empty."

	{
		String lf.
		String cr.
		String crlf } do: [ :end |
			| layout last |
			layout := self layoutOf: 'abc' , end width: 1000.
			last := layout text string size + 1.
			self assert: layout lines size equals: 2.
			self assert: layout height equals: 2 * layout lineHeight.
			self assert: (layout lineAtIndex: last) identicalTo: layout lines last.
			self assert: (layout caretAt: 5 @ (layout lineHeight + 2)) index equals: last.
			self assert: (layout rectangleOfCaret: (layout lines last line caretAt: last)) origin equals: 0 @ layout lineHeight.
			self assert: (layout caretBelow: (layout lines first line caretAt: 2)) index equals: last.
			self assert: (self placesFrom: layout lines last line firstCaret in: layout with: #caretLeftOf:) equals: {
					last.
					4.
					3.
					2.
					1 } ]
]

{ #category : 'tests' }
BidiTextLayoutTest >> testLineAfterTheLastLineFeedFromRightToLeft [
	"The empty line takes the direction that was asked for all paragraphs."

	| layout |
	layout := BidiTextLayout onText: (BidiText on: 'abc' , String lf level: 1) font: StandardFonts defaultFont width: 200.
	self assert: layout lines size equals: 2.
	self assert: (layout rectangleOfCaret: layout lines last line firstCaret) left equals: 200
]

{ #category : 'tests' }
BidiTextLayoutTest >> testLinesAreCutAtSpaces [

	| layout |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	self assert: layout lines size > 1.
	self assert: layout height equals: layout lines size * layout lineHeight.
	layout lines allButLast do: [ :each | self assert: (layout text string at: each line stop) equals: Character space ].
	self assert: (String empty join: (layout lines collect: [ :each | each line string ])) equals: layout text string
]

{ #category : 'tests' }
BidiTextLayoutTest >> testMarksHaveNoWidthUntilShown [

	| layout hidden |
	layout := self layoutOf: BidiSamples titleInArabicIsolated width: 1000.
	hidden := (BidiMarkFinder on: layout text string) marks first index.
	self assertEmpty: (layout rectanglesFrom: hidden to: hidden).
	layout showsMarks: true.
	self assert: (self widthOf: (layout rectanglesFrom: hidden to: hidden)) > 0
]

{ #category : 'tests' }
BidiTextLayoutTest >> testNewWidthCutsAgain [

	| layout |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	self assert: layout lines size > 1.
	layout width: 5000.
	self assert: layout lines size equals: 1
]

{ #category : 'tests' }
BidiTextLayoutTest >> testNoLineIsWiderThanTheLayout [
	"The space at the end of a line may go over the border."

	| layout |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	layout lines do: [ :each |
			| lastLetter |
			lastLetter := (each line start to: each line stop) reverse detect: [ :place | (layout text string at: place) isSeparator not ].
			self assert: (self widthOf: (each rectanglesFrom: each line start to: lastLetter)) <= 200 ]
]

{ #category : 'tests' }
BidiTextLayoutTest >> testParagraphFromRightToLeftIsAtTheRight [

	| layout |
	layout := self layoutOf: BidiSamples hebrewArticle width: 200.
	layout lines do: [ :each | self assert: (each edges last closeTo: 200) ].
	self assert: (layout rectanglesFrom: 1 to: 1) first right closeTo: 200
]

{ #category : 'tests' }
BidiTextLayoutTest >> testSelectionInTwoPieces [
	"The choice begins in the part from left to right and ends in the one from right to left. On the screen, letters that are not chosen lie between."

	| layout rectangles |
	layout := self layoutOf: BidiSamples titleInArabic width: 1000.
	rectangles := layout rectanglesFrom: 10 to: 18.
	self assert: rectangles size equals: 2.
	self assert: rectangles first right < rectangles last left
]

{ #category : 'tests' }
BidiTextLayoutTest >> testSelectionIsAsWideAsItsCharacters [

	| layout |
	layout := self layoutOf: BidiSamples titleInArabic width: 1000.
	1 to: layout text string size by: 3 do: [ :first |
			first to: layout text string size by: 4 do: [ :last |
					| each |
					each := (first to: last) collect: [ :place | self widthOf: (layout rectanglesFrom: place to: place) ].
					self assert: ((self widthOf: (layout rectanglesFrom: first to: last)) closeTo: each sum) ] ]
]

{ #category : 'tests' }
BidiTextLayoutTest >> testShownMarksKeepTheOrder [

	| layout order |
	layout := self layoutOf: BidiSamples titleInArabicIsolated width: 1000.
	order := layout lines first line visualOrder.
	layout showsMarks: true.
	self assert: layout lines first line visualOrder equals: order
]

{ #category : 'helpers' }
BidiTextLayoutTest >> widthOf: anArrayOfRectangles [

	^ anArrayOfRectangles inject: 0 into: [ :sum :each | sum + each width ]
]

"
I test the lines and the caret with the rules of pharo-unicode-segmentation.
"
Class {
	#name : 'BidiWrappingTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Wrapping-Tests',
	#package : 'Bidi-Wrapping-Tests'
}

{ #category : 'tests' }
BidiWrappingTest >> testCaretGoesOverAnEmoji [
	"A family: four people, joined by three invisible characters."

	| paragraph caret |
	paragraph := BidiParagraph on: (#( 16r1F468 16r200D 16r1F469 16r200D 16r1F467 16r200D 16r1F466 16r61 )
			              collect: [ :each | Character codePoint: each ]
			              as: WideString).
	paragraph stopCaretsAtGraphemes.
	caret := paragraph line firstCaret right.
	self assert: caret index equals: 8.
	self assert: caret left index equals: 1
]

{ #category : 'tests' }
BidiWrappingTest >> testCutsWhereALineMayEnd [
	"The hyphen ends a line, and the space is not needed."

	| lines |
	lines := (BidiParagraph on: 'A well-known fact') linesOfWidth: 8 measuredBy: [ :text | text size ].
	self assert: (lines collect: [ :each | each string ]) equals: #( 'A well-' 'known ' 'fact' )
]

{ #category : 'tests' }
BidiWrappingTest >> testEmptyParagraph [

	| lines |
	lines := (BidiParagraph on: '') linesOfWidth: 5 measuredBy: [ :part | part size ].
	self assert: lines size equals: 1.
	self assertEmpty: lines first string
]

{ #category : 'tests' }
BidiWrappingTest >> testLayoutWithTheseLines [

	| layout font |
	font := StandardFonts defaultFont.
	layout := BidiTextLayout on: BidiSamples hebrewArticle font: font width: 200.
	layout cutLinesWith: [ :paragraph | paragraph placesToCutForWidth: 200 measuredBy: [ :text | font widthOfString: text ] ].
	self assert: layout lines size > 1.
	layout lines do: [ :each | self assert: (font widthOfString: each line string trimRight) <= 200 ]
]

{ #category : 'tests' }
BidiWrappingTest >> testLinesHoldTheWholeText [

	BidiSamples all do: [ :each |
			| lines |
			lines := (BidiParagraph on: each value) linesOfWidth: 20 measuredBy: [ :text | text size ].
			self assert: (String empty join: (lines collect: [ :line | line string ])) equals: each value.
			lines do: [ :line | self assert: line string trimRight size <= 20 ] ]
]

{ #category : 'tests' }
BidiWrappingTest >> testSecondParagraph [
	"The places are those of the whole string."

	| text lines |
	text := BidiText on: 'one' , String cr , 'two three'.
	lines := text paragraphs second linesOfWidth: 5 measuredBy: [ :part | part size ].
	self assert: (lines collect: [ :each | each start ]) equals: #( 5 9 ).
	self assert: lines last stop equals: 13
]

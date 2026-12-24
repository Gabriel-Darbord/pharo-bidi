Class {
	#name : 'BidiLineTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
BidiLineTest >> assert: aString level: aLevel shows: anotherString [

	self assert: (BidiNotation encode: (self lineOn: aString level: aLevel) visualString) equals: anotherString
]

{ #category : 'accessing' }
BidiLineTest >> lineOn: aString level: aLevel [

	^ (BidiParagraph on: (BidiNotation decode: aString) level: aLevel) line
]

{ #category : 'tests' }
BidiLineTest >> testBracketsAreMirrored [
	"Rule L4."

	self assert: 'A(B)C' level: 1 shows: 'C(B)A'.
	self assert: 'A(b)C' level: 1 shows: 'C(b)A'.
	self assert: 'a(B)c' level: 0 shows: 'a(B)c'
]

{ #category : 'tests' }
BidiLineTest >> testExamplesOfTheReport [
	"The examples of rule L2 in UAX #9, where the capital letters are from right to left. The marks are left out here, and so are the quotes that lean to one side."

	self assert: 'car means CAR.' level: 0 shows: 'car means RAC.'.
	self assert: 'car MEANS CAR.' level: 1 shows: '.RAC SNAEM car'.
	self
		assert: 'he said "{car MEANS CAR}." "<IT DOES}, she agreed.'
		level: 0
		shows: 'he said "RAC SNAEM car." "SEOD TI, she agreed.'.
	self assert: 'DID YOU SAY ''<he said "{car MEANS CAR}"}''?' level: 1 shows: '?''he said "RAC SNAEM car"'' YAS UOY DID'
]

{ #category : 'tests' }
BidiLineTest >> testHiddenCharactersAreLeftOut [

	self assert: 'a{B}c' level: 0 shows: 'aBc'.
	self assert: 'A!' level: 0 shows: 'A!'.
	self assert: 'A!~' level: 0 shows: '!A'.
	self assert: (BidiParagraph on: 'ab' , String crlf) line visualString equals: 'ab'
]

{ #category : 'tests' }
BidiLineTest >> testLineOutsideTheParagraph [

	| paragraph |
	paragraph := BidiParagraph on: 'abc'.
	#( 0 2 2 4 3 1 ) pairsDo: [ :first :last |
			self
				should: [ paragraph lineFrom: first to: last ]
				raise: Error
				whoseDescriptionIncludes: 'is not inside the paragraph'
				description: 'a line is a part of the paragraph' ].
	self assertEmpty: (paragraph lineFrom: 2 to: 1) runs
]

{ #category : 'tests' }
BidiLineTest >> testLinesAreNotTheOrderOfTheParagraph [
	"A long text from right to left in a sentence from left to right: each line has its own beginning of the text."

	| paragraph lines |
	paragraph := BidiParagraph leftToRightOn: (BidiNotation decode: 'he said ONE TWO THREE FOUR ok').
	self assert: (BidiNotation encode: paragraph line visualString) equals: 'he said RUOF EERHT OWT ENO ok'.
	lines := paragraph linesEndingAt: #( 16 ).
	self assert: (lines collect: [ :each | BidiNotation encode: each visualString ]) equals: #( 'he said OWT ENO ' 'RUOF EERHT ok' )
]

{ #category : 'tests' }
BidiLineTest >> testLinesEndingAt [

	| paragraph |
	paragraph := BidiText on: 'x' , String lf , 'one two three'.
	paragraph := paragraph paragraphs last.
	self assert: ((paragraph linesEndingAt: #( 6 10 )) collect: [ :each | each string ]) equals: #( 'one ' 'two ' 'three' ).
	self assert: ((paragraph linesEndingAt: #( 6 15 )) collect: [ :each | each string ]) equals: #( 'one ' 'two three' ).
	self assert: ((paragraph linesEndingAt: #(  )) collect: [ :each | each string ]) equals: #( 'one two three' ).
	self assert: ((BidiParagraph on: '') linesEndingAt: #(  )) size equals: 1
]

{ #category : 'tests' }
BidiLineTest >> testMarksStayAfterTheirLetter [
	"Rule L3."

	self assert: 'AB*C' level: 1 shows: 'CB*A'.
	self assert: 'AB**' level: 1 shows: 'B**A'.
	self assert: '*AB' level: 1 shows: 'BA*'
]

{ #category : 'tests' }
BidiLineTest >> testNumbersStayFromLeftToRight [

	self assert: 'ABC 123 DEF' level: 1 shows: 'FED 123 CBA'.
	self assert: 'abc ABC 12.5% x' level: 0 shows: 'abc 12.5% CBA x'
]

{ #category : 'tests' }
BidiLineTest >> testPlaces [

	| line |
	line := self lineOn: 'ab CD 12' level: 0.
	self assert: ((1 to: 8) collect: [ :index | line visualIndexOf: index ]) equals: #( 1 2 3 8 7 6 4 5 ).
	self assert: line visualOrder equals: #( 1 2 3 7 8 6 5 4 ).
	self assert: (line stringIndexAt: 4) equals: 7.
	#( 0 9 ) do: [ :index |
			self should: [ line visualIndexOf: index ] raise: SubscriptOutOfBounds.
			self should: [ line stringIndexAt: index ] raise: SubscriptOutOfBounds ]
]

{ #category : 'tests' }
BidiLineTest >> testPlacesAreThoseOfTheWholeString [

	| text line |
	text := BidiText on: (BidiNotation decode: 'one' , String lf , 'ABC').
	line := text paragraphs last line.
	self assert: line start equals: 5.
	self assert: (line visualIndexOf: 5) equals: 3.
	self assert: (line stringIndexAt: 1) equals: 7.
	self assert: (text paragraphAt: 6) identicalTo: text paragraphs last.
	self assert: (text paragraphAt: 8) identicalTo: text paragraphs last.
	self assert: (text paragraphAt: 4) identicalTo: text paragraphs first
]

{ #category : 'tests' }
BidiLineTest >> testRuns [
	"The brackets take the direction of the word before them, because the paragraph is from right to left and there is no letter of that direction between them: rule N0."

	| runs |
	runs := (self lineOn: 'ab CD (e)' level: 1) runs.
	self
		assert: (runs collect: [ :run |
					 {
						 (BidiNotation encode: run string).
						 (BidiNotation encode: run visualString).
						 run level.
						 run visualStart.
						 run visualStop } ])
		equals: #( #( ')' '(' 1 1 1 ) #( 'e' 'e' 2 2 2 ) #( ' CD (' ') DC ' 1 3 7 ) #( 'ab' 'ab' 2 8 9 ) )
]

{ #category : 'tests' }
BidiLineTest >> testSelection [
	"One selection in the string can be two pieces on the line."

	| line |
	line := self lineOn: 'abc DEF ghi' level: 0.
	self assert: (line visualRangesFrom: 2 to: 3) equals: { (2 to: 3) }.
	self assert: (line visualRangesFrom: 2 to: 5) equals: {
			(2 to: 4).
			(7 to: 7) }.
	self assert: (line visualRangesFrom: 2 to: 7) equals: { (2 to: 7) }.
	self assert: (line visualRangesFrom: 1 to: 11) equals: { (1 to: 11) }.
	self assert: (line visualRangesFrom: 5 to: 4) equals: #(  ).
	self assert: (line visualRangesFrom: 0 to: 99) equals: { (1 to: 11) }
]

{ #category : 'tests' }
BidiLineTest >> testSeparatorsTakeTheLevelOfTheParagraph [

	self assert: (self lineOn: 'AB ' , String tab , 'CD' level: 0) levels asArray equals: #( 1 1 0 0 1 1 )
]

{ #category : 'tests' }
BidiLineTest >> testWhiteSpaceAtTheEndTakesTheLevelOfTheParagraph [
	"Rule L1. The space between the two words is at the end of the first line when the text is cut there."

	| paragraph |
	paragraph := BidiParagraph leftToRightOn: (BidiNotation decode: 'ABC DEF').
	self assert: paragraph line levels asArray equals: #( 1 1 1 1 1 1 1 ).
	self assert: (paragraph lineFrom: 1 to: 4) levels asArray equals: #( 1 1 1 0 ).
	self assert: (BidiNotation encode: (paragraph lineFrom: 1 to: 4) visualString) equals: 'CBA '.
	self assert: (paragraph lineFrom: 5 to: 7) levels asArray equals: #( 1 1 1 )
]

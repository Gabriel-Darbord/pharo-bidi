Class {
	#name : 'BidiCaretTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiCaretTest >> lineOn: aString level: aLevel [

	^ (BidiParagraph on: (BidiNotation decode: aString) level: aLevel) line
]

{ #category : 'accessing' }
BidiCaretTest >> stepsToTheLeftIn: aLine [

	| caret |
	caret := aLine rightmostCaret.
	^ Array streamContents: [ :stream |
			  [ caret isNotNil ] whileTrue: [
					  stream nextPut: {
							  caret index.
							  caret visualIndex }.
					  caret := caret left ] ]
]

{ #category : 'accessing' }
BidiCaretTest >> stepsToTheRightIn: aLine [
	"Answer the place in the string and the place on the line of each caret, from the left end to the right end."

	| caret |
	caret := aLine leftmostCaret.
	^ Array streamContents: [ :stream |
			  [ caret isNotNil ] whileTrue: [
					  stream nextPut: {
							  caret index.
							  caret visualIndex }.
					  caret := caret right ] ]
]

{ #category : 'tests' }
BidiCaretTest >> testCaretOutsideTheLine [

	| line |
	line := self lineOn: 'ab' level: 0.
	self should: [ line caretAt: 0 ] raise: SubscriptOutOfBounds.
	self should: [ line caretAt: 4 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
BidiCaretTest >> testCaretStopsOfTheUser [
	"A family of three emoji with joiners is one grapheme. Only a program that knows graphemes can tell."

	| string paragraph |
	string := 'a' , (String withAll: (#( 16r1F468 16r200D 16r1F469 16r200D 16r1F467 ) collect: [ :each | each asCharacter ])) , 'b'.
	paragraph := BidiParagraph on: string.
	paragraph caretStops: [ :index | #( 1 2 7 ) includes: index ].
	self assert: (self stepsToTheRightIn: paragraph line) equals: #( #( 1 1 ) #( 2 2 ) #( 7 7 ) #( 8 8 ) )
]

{ #category : 'tests' }
BidiCaretTest >> testClick [

	| line caret |
	line := self lineOn: 'ab CD' level: 0.
	caret := line caretAtVisualIndex: 4 onRight: false.
	self
		assert: {
				caret index.
				caret visualIndex }
		equals: #( 6 4 ).
	caret := line caretAtVisualIndex: 4 onRight: true.
	self
		assert: {
				caret index.
				caret visualIndex }
		equals: #( 5 5 ).
	caret := line caretAtVisualIndex: 1 onRight: true.
	self
		assert: {
				caret index.
				caret visualIndex }
		equals: #( 2 2 )
]

{ #category : 'tests' }
BidiCaretTest >> testClickOnALineFeed [
	"A line feed has a place on the line but nothing is drawn there. The caret stays before it."

	{
		String lf.
		String crlf } do: [ :end |
			#( 0 1 ) do: [ :level |
					| line |
					line := (BidiParagraph on: 'abc' , end level: level) line.
					4 to: line stop do: [ :place |
							#( true false ) do: [ :onRight |
								self assert: (line caretAtVisualIndex: (line visualIndexOf: place) onRight: onRight) index equals: 4 ] ] ] ]
]

{ #category : 'tests' }
BidiCaretTest >> testClickOnAMark [

	| line |
	line := self lineOn: 'AB*C' level: 1.
	#( 2 3 ) do: [ :visualIndex |
			self assert: (line caretAtVisualIndex: visualIndex onRight: false) index equals: 4.
			self assert: (line caretAtVisualIndex: visualIndex onRight: true) index equals: 2 ]
]

{ #category : 'tests' }
BidiCaretTest >> testComparing [

	| line |
	line := self lineOn: 'ab CD' level: 0.
	self assert: (line caretAt: 2) equals: (line caretAt: 2).
	self assert: (line caretAt: 2) hash equals: (line caretAt: 2) hash.
	self deny: (line caretAt: 2) equals: (line caretAt: 3).
	self deny: (line caretAt: 2) equals: ((self lineOn: 'ab CD' level: 0) caretAt: 2)
]

{ #category : 'tests' }
BidiCaretTest >> testEmptyLine [

	| line |
	#( 0 1 ) do: [ :level |
			line := self lineOn: '' level: level.
			self assert: line firstCaret visualIndex equals: 1.
			self assert: (line caretsAt: 1) size equals: 1.
			self assert: line firstCaret right isNil.
			self assert: line firstCaret left isNil ]
]

{ #category : 'tests' }
BidiCaretTest >> testEndOfALineBeforeALineSeparator [
	"UAX #14 cuts after LINE SEPARATOR, and the paragraph goes on. At a cut after a space, the last caret stays after the space."

	| paragraph |
	paragraph := BidiParagraph on: 'abc' , 16r2028 asCharacter asString , 'de fg'.
	self assert: ((paragraph linesEndingAt: #( 4 7 )) collect: [ :each | each lastCaret index ]) equals: #( 4 8 10 )
]

{ #category : 'tests' }
BidiCaretTest >> testEndOfALineBeforeItsLineFeed [
	"The last caret is before the line feed: text that is typed there stays on the line. The same with a carriage return and a line feed, in both directions."

	{
		String lf.
		String cr.
		String crlf } do: [ :end |
			#( 0 1 ) do: [ :level |
					| line |
					line := (BidiText on: 'abc' , end , 'def' level: level) paragraphs first line.
					self assert: line lastCaret index equals: 4.
					self assert: line lastCaret equals: (line caretAt: 4).
					self
						assert: (level = 0
								 ifTrue: [ line rightmostCaret ]
								 ifFalse: [ line leftmostCaret ]) index
						equals: 4 ] ]
]

{ #category : 'tests' }
BidiCaretTest >> testEndsOfALine [
	"The end of the line belongs to the direction of the paragraph. After the last letter of 'ab CD' the text goes on at the right for a new word in English, and at the left for one in Hebrew."

	| line |
	line := self lineOn: 'ab CD' level: 0.
	self assert: line firstCaret visualIndex equals: 1.
	self assert: line lastCaret visualIndex equals: 6.
	self assert: ((line caretsAt: 6) collect: [ :each | each visualIndex ]) equals: #( 6 4 ).
	line := self lineOn: 'ab CD' level: 1.
	self assert: line firstCaret visualIndex equals: 6.
	self assert: line lastCaret visualIndex equals: 1.
	self assert: line leftmostCaret index equals: 6
]

{ #category : 'tests' }
BidiCaretTest >> testLineWithOnlyALineFeed [

	{
		String lf.
		String crlf } do: [ :end |
			#( 0 1 ) do: [ :level |
					| line |
					line := (BidiParagraph on: end level: level) line.
					self assert: line firstCaret index equals: 1.
					self assert: line lastCaret index equals: 1.
					self assert: line lastCaret visualIndex equals: line firstCaret visualIndex.
					self assert: line firstCaret right isNil.
					self assert: line firstCaret left isNil ] ]
]

{ #category : 'tests' }
BidiCaretTest >> testMoving [

	| line |
	line := self lineOn: 'ab CD e' level: 0.
	self assert: (self stepsToTheRightIn: line) equals: #( #( 1 1 ) #( 2 2 ) #( 3 3 ) #( 4 4 ) #( 5 5 ) #( 4 6 ) #( 7 7 ) #( 8 8 ) ).
	self assert: (self stepsToTheLeftIn: line) equals: #( #( 8 8 ) #( 7 7 ) #( 6 6 ) #( 5 5 ) #( 6 4 ) #( 3 3 ) #( 2 2 ) #( 1 1 ) )
]

{ #category : 'tests' }
BidiCaretTest >> testMovingBeforeALineFeed [
	"No key leads to a place after the line feed: this is the beginning of the next line."

	| line |
	{
		String lf.
		String crlf } do: [ :end |
			line := (BidiParagraph on: 'abc' , end) line.
			self assert: ((self stepsToTheRightIn: line) collect: [ :each | each first ]) equals: #( 1 2 3 4 ).
			self assert: ((self stepsToTheLeftIn: line) collect: [ :each | each first ]) equals: #( 4 3 2 1 ).
			line := (BidiParagraph on: (BidiNotation decode: 'ABC') , end) line.
			self assert: ((self stepsToTheLeftIn: line) collect: [ :each | each first ]) equals: #( 1 2 3 4 ).
			self assert: ((self stepsToTheRightIn: line) collect: [ :each | each first ]) equals: #( 4 3 2 1 ) ]
]

{ #category : 'tests' }
BidiCaretTest >> testMovingOverHiddenCharacters [
	"One step goes over one character that is drawn, whatever marks are beside it."

	self assert: (self stepsToTheRightIn: (self lineOn: 'a{B}c' level: 0)) size equals: 4.
	self assert: (self stepsToTheLeftIn: (self lineOn: 'a{B}c' level: 0)) size equals: 4
]

{ #category : 'tests' }
BidiCaretTest >> testMovingOverMarks [
	"A mark is no place for a caret, in both directions of the text."

	self assert: (self stepsToTheRightIn: (self lineOn: 'AB*C' level: 1)) equals: #( #( 5 1 ) #( 4 2 ) #( 2 4 ) #( 1 5 ) ).
	self assert: (self stepsToTheLeftIn: (self lineOn: 'AB*C' level: 1)) equals: #( #( 1 5 ) #( 2 4 ) #( 4 2 ) #( 5 1 ) ).
	self assert: (self stepsToTheRightIn: (self lineOn: 'ab*c' level: 0)) equals: #( #( 1 1 ) #( 2 2 ) #( 4 4 ) #( 5 5 ) )
]

{ #category : 'tests' }
BidiCaretTest >> testTwoPlacesWhereTheDirectionChanges [
	"In 'ab CD', the caret between the space and C is at the left of the word when it follows the space, and at its right when it is before C."

	| line carets |
	line := self lineOn: 'ab CD' level: 0.
	carets := line caretsAt: 4.
	self assert: (carets collect: [ :each | each visualIndex ]) equals: #( 4 6 ).
	self assert: (carets collect: [ :each | each isRightToLeft ]) equals: #( false true ).
	self assert: (line caretAt: 4) equals: carets first.
	self assert: (line caretsAt: 2) size equals: 1.
	self assert: (line caretsAt: 5) size equals: 1
]

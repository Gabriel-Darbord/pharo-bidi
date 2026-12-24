"
I check what must hold for every line, on random texts with letters of both directions, numbers, brackets and direction marks. The random numbers always begin with the same seed, so a failure comes back.
"
Class {
	#name : 'BidiRandomLinesTest',
	#superclass : 'TestCase',
	#instVars : [
		'random'
	],
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiRandomLinesTest >> alphabet [
	"Letters, numbers, separators, spaces, marks on letters, brackets, and all the direction marks."

	^ #( 16r61 16r62 16r5D0 16r5D1 16r627 16r31 16r32 16r661 16r2B 16r24 16r2C 16r300 16r5B8 16rAD 16r9 16r20 16r20 16r21 16r28 16r29
	     16r5B 16r5D 16r2329 16r3009 16r200E 16r200F 16r61C 16r202A 16r202B 16r202C 16r202D 16r202E 16r2066 16r2067 16r2068 16r2069 )
]

{ #category : 'running' }
BidiRandomLinesTest >> check: line from: aCaret with: aBlock [

	| caret next passed drawn |
	caret := aCaret.
	passed := 0.
	drawn := [ :one :other |
		         ((one min: other) to: (one max: other) - 1) count: [ :visualIndex |
			         (line paragraph isHidden: (line stringIndexAt: visualIndex)) not ] ].
	[ (next := aBlock value: caret) isNotNil ] whileTrue: [
			self assert: (line isCaretStop: next index).
			self assert: (drawn value: caret visualIndex value: next visualIndex) > 0.
			passed := passed + (drawn value: caret visualIndex value: next visualIndex).
			caret := next ].
	self assert: passed equals: (drawn value: 1 value: line size + 1)
]

{ #category : 'running' }
BidiRandomLinesTest >> randomLinesDo: aBlock [
	"Give the block some lines of 1000 paragraphs, each cut at a random place."

	1000 timesRepeat: [
			| string paragraph |
			string := self randomString.
			paragraph := BidiParagraph on: string level: (#( nil 0 1 ) atRandom: random).
			(paragraph linesEndingAt: { (random nextInteger: string size) }) do: aBlock ]
]

{ #category : 'accessing' }
BidiRandomLinesTest >> randomString [
	"Some paragraphs end with a line feed, or with a carriage return and a line feed."

	| end |
	end := {
		       String empty.
		       String lf.
		       String crlf } atRandom: random.
	^ ((1 to: (random nextInteger: 60)) collect: [ :index | (self alphabet atRandom: random) asCharacter ] as: String) , end
]

{ #category : 'running' }
BidiRandomLinesTest >> setUp [

	super setUp.
	random := Random seed: 42
]

{ #category : 'tests' }
BidiRandomLinesTest >> testCaretGoesFromEndToEnd [
	"To the right, the caret always goes further to the right, stops only where it may, and arrives after the last character that is drawn. The same to the left."

	self randomLinesDo: [ :line |
			self check: line from: line leftmostCaret with: [ :caret | caret right ].
			self check: line from: line rightmostCaret with: [ :caret | caret left ] ]
]

{ #category : 'tests' }
BidiRandomLinesTest >> testCaretsTouchTheirCharacters [
	"The caret of an index is at an edge of the character before the index or of the one at the index."

	self randomLinesDo: [ :line |
			line start to: line stop + 1 do: [ :index |
					| before after |
					before := index > line start
						          ifTrue: [
								          (line visualIndexOf: index - 1) + ((line levelAt: index - 1) odd
									           ifTrue: [ 0 ]
									           ifFalse: [ 1 ]) ]
						          ifFalse: [ line firstCaret visualIndex ].
					after := index <= line stop
						         ifTrue: [ (line visualIndexOf: index) + ((line levelAt: index) bitAnd: 1) ]
						         ifFalse: [ (line caretAt: index isAfterCharacter: false) visualIndex ].
					self assertCollection: ((line caretsAt: index) collect: [ :each | each visualIndex ] as: Set) hasSameElements: {
							before.
							after } asSet ] ]
]

{ #category : 'tests' }
BidiRandomLinesTest >> testClicksAndKeysStayBeforeTheLineFeed [
	"No click and no end of a line gives a place after the line feed."

	self randomLinesDo: [ :line |
			| last |
			last := line endOfText + 1.
			self assert: line lastCaret index equals: last.
			1 to: line size do: [ :visualIndex |
					#( true false ) do: [ :onRight |
							| caret |
							caret := line caretAtVisualIndex: visualIndex onRight: onRight.
							self assert: (caret index between: line start and: last).
							self assert: (line isCaretStop: caret index) ] ] ]
]

{ #category : 'tests' }
BidiRandomLinesTest >> testSelectionCoversTheChosenCharacters [

	self randomLinesDo: [ :line |
			| first last ranges covered |
			first := line start + (random nextInteger: line size) - 1.
			last := first + (random nextInteger: line stop - first + 1) - 1.
			ranges := line visualRangesFrom: first to: last.
			covered := ranges flatCollect: [ :range | range collect: [ :each | line stringIndexAt: each ] ].
			self assert: covered asArray sorted equals: (first to: last) asArray.
			"The ranges go from left to right and never touch."
			ranges overlappingPairsDo: [ :one :next | self assert: one last + 1 < next first ] ]
]

{ #category : 'tests' }
BidiRandomLinesTest >> testThereAndBack [
	"Each place of the string goes to one place on the line and back, and the list of all places agrees."

	self randomLinesDo: [ :line |
			| visualIndexes |
			visualIndexes := (line start to: line stop) collect: [ :index | line visualIndexOf: index ].
			self assert: visualIndexes sorted equals: (1 to: line size) asArray.
			self assert: (visualIndexes collect: [ :each | line stringIndexAt: each ]) equals: (line start to: line stop) asArray.
			self assert: (line visualOrder collect: [ :index | line visualIndexOf: index ]) equals: (1 to: line size) asArray ]
]

{ #category : 'tests' }
BidiRandomLinesTest >> testVisualStringHasTheDrawnCharacters [

	self randomLinesDo: [ :line |
			| drawn characters |
			characters := BidiCharacters current.
			drawn := (line start to: line stop) reject: [ :index | line paragraph isHidden: index ] thenCollect: [ :index |
					         | character |
					         character := line paragraph string at: index.
					         (line levelAt: index) odd
						         ifTrue: [ (characters mirrorOf: character) ifNil: [ character ] ]
						         ifFalse: [ character ] ].
			self assert: line visualString asArray sorted equals: drawn sorted ]
]

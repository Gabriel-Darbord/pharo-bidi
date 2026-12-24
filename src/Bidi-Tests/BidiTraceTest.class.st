"
I test that a `BidiTrace` names the rule that gave a level, and that the levels are those of the paragraph.
"
Class {
	#name : 'BidiTraceTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-View',
	#package : 'Bidi-Tests',
	#tag : 'View'
}

{ #category : 'helpers' }
BidiTraceTest >> levelsOf: anArrayOfTraces [

	^ anArrayOfTraces collect: [ :each | each level ] as: ByteArray
]

{ #category : 'tests' }
BidiTraceTest >> testInvisibleCharacterHasAName [

	| trace |
	trace := (self tracesOf: (String with: (Character codePoint: 16r202E) with: $a)) first.
	self assert: trace label equals: 'RLO'.
	self assert: trace codePointString equals: 'U+202E'
]

{ #category : 'tests' }
BidiTraceTest >> testLevelsAreThoseOfTheLine [

	BidiSamples all do: [ :each |
			| line |
			line := (BidiParagraph on: each value) line.
			self assert: (self levelsOf: (BidiTrace allForLine: line)) equals: line levels ]
]

{ #category : 'tests' }
BidiTraceTest >> testLevelsOfRandomParagraphs [

	| random characters |
	random := Random seed: 70.
	characters := #( 16r61 16r5D0 16r627 16r31 16r661 16r2B 16r2C 16r300 16r20 16r28 16r29 16r5B 16r5D 16r9 16r202A 16r202B 16r202C
	                 16r202D 16r202E 16r2066 16r2067 16r2068 16r2069 16r200B ).
	300 timesRepeat: [
			| string line |
			string := (1 to: 1 + (random nextInteger: 30))
				          collect: [ :each | Character codePoint: (characters atRandom: random) ]
				          as: WideString.
			line := (BidiParagraph on: string) line.
			self assert: (self levelsOf: (BidiTrace allForLine: line)) equals: line levels ]
]

{ #category : 'tests' }
BidiTraceTest >> testNamesTheRules [

	| traces |
	traces := self tracesOf: (String
			           with: $a
			           with: $(
			           with: (Character codePoint: 16r5D0)
			           with: $1
			           with: $)).
	self assert: (traces collect: [ :each | each levelRule ]) equals: #( 'X6' 'X6' 'I1' 'I1' 'X6' ).
	self assert: (traces collect: [ :each | each level ]) equals: #( 0 0 1 2 0 ).
	self assert: traces second stepsString equals: (String streamContents: [ :stream |
				 stream
					 nextPutAll: 'N0 ON';
					 nextPut: (Character codePoint: 16r2192);
					 nextPut: $L ])
]

{ #category : 'tests' }
BidiTraceTest >> testRuleL1 [
	"A tab between two Hebrew letters gets level 1, and then rule L1 gives it back the level of the paragraph."

	| alef traces |
	alef := Character codePoint: 16r5D0.
	traces := BidiTrace allForLine: (BidiText on: (String with: alef with: Character tab with: alef) level: 0) paragraphs first line.
	self assert: (self levelsOf: traces) equals: #[ 1 0 1 ].
	self assert: traces second levelRule equals: 'L1'
]

{ #category : 'helpers' }
BidiTraceTest >> tracesOf: aString [

	^ BidiTrace allForLine: (BidiParagraph on: aString) line
]

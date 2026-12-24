"
I am one random paragraph, with the levels and the order that other implementations gave it. `scripts/compare/generate.py` writes a file of such paragraphs, and its text says what is in a line. The page `docs/testing.md` says how to run it, and what it has found.

```smalltalk
(BidiComparison readFrom: 'cases.txt' asFileReference) reject: [ :each | each agreesWithICU ]
```
"
Class {
	#name : 'BidiComparison',
	#superclass : 'Object',
	#instVars : [
		'codePoints',
		'requestedLevel',
		'level',
		'ends',
		'levels',
		'order',
		'shown'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Tests-Comparison',
	#package : 'Bidi-Tests',
	#tag : 'Comparison'
}

{ #category : 'instance creation' }
BidiComparison class >> readFrom: aFileReference [

	^ aFileReference contents lines collect: [ :line | self new setFields: (line splitOn: $;) ]
]

{ #category : 'testing' }
BidiComparison >> agreesWithICU [
	"Compare the level of the paragraph, and for each line the levels and the order."

	| lines |
	lines := self lines.
	^ self paragraph level = level and: [
			  ((lines flatCollect: [ :line | line levels ] as: Array) with: levels collect: [ :here :there | there ifNotNil: [ here ] ])
			  = levels and: [ (self visualOrderOf: lines) = (order collect: [ :index | index + 1 ]) ] ]
]

{ #category : 'testing' }
BidiComparison >> agreesWithPythonBidi [
	"python-bidi answers the characters of the paragraph on one line. It does not mirror them."

	^ ((self visualOrderOf: { self paragraph line }) collect: [ :index | codePoints at: index ]) = shown
]

{ #category : 'initialization' }
BidiComparison >> codePointsIn: aString [

	^ aString substrings collect: [ :each | Integer readFrom: each base: 16 ]
]

{ #category : 'accessing' }
BidiComparison >> description [
	"Answer both answers, for a person to look at."

	| paragraph |
	paragraph := self paragraph.
	^ String streamContents: [ :stream |
			  {
				  ('types' -> (paragraph types collect: [ :each | BidiTypes nameOf: each ] as: Array)).
				  ('code points' -> (codePoints collect: [ :each | each printStringBase: 16 ])).
				  ('line ends' -> ends).
				  ('level asked, there, here' -> {
					   requestedLevel.
					   level.
					   paragraph level }).
				  ('levels there' -> levels).
				  ('levels here' -> (self lines flatCollect: [ :line | line levels ] as: Array)).
				  ('order there' -> (order collect: [ :index | index + 1 ])).
				  ('order here' -> (self visualOrderOf: self lines)).
				  ('python-bidi' -> (shown collect: [ :each | each printStringBase: 16 ])) } do: [ :each |
					  stream
						  nextPutAll: each key;
						  nextPutAll: ': '.
					  each value do: [ :item | stream nextPutAll: item asString ] separatedBy: [ stream space ].
					  stream lf ] ]
]

{ #category : 'testing' }
BidiComparison >> hasAnswerOfPythonBidi [

	^ shown isNotEmpty
]

{ #category : 'known differences' }
BidiComparison >> hasContextBeforeIsolate [
	"Rule N0 can give a pair of brackets the direction of the last strong type before it. When an isolate is between the two, python-bidi takes the first strong type of the text before the isolate, and not the last."

	| resolver |
	resolver := BidiResolver on: self string level: requestedLevel.
	resolver ruleX1.
	^ resolver isolatingRunSequences anySatisfy: [ :sequence |
			  sequence gather.
			  self hasContextBeforeIsolateIn: sequence of: resolver ]
]

{ #category : 'known differences' }
BidiComparison >> hasContextBeforeIsolateIn: sequence of: resolver [
	"Look only at the pairs that take the direction of what is before them. After rule N0, the types before a pair are those that the rule saw for this pair."

	| pairs |
	sequence
		ruleW1;
		ruleW2;
		ruleW3;
		ruleW4;
		ruleW5;
		ruleW6;
		ruleW7.
	pairs := sequence bracketPairs select: [ :pair | pair hasStrong and: [ (pair hasStrong: sequence embeddingType) not ] ].
	sequence ruleN0.
	^ pairs anySatisfy: [ :pair |
			  | context |
			  context := (1 to: pair opening - 1) findLast: [ :index | (sequence types at: index) <= AN ].
			  context > 0 and: [
					  (context + 1 to: pair opening - 1) anySatisfy: [ :index |
							  ((resolver types at: (sequence positionAt: index)) between: LRI and: FSI) and: [
								  (sequence positionAt: index + 1) - (sequence positionAt: index) > 1 ] ] ] ]
]

{ #category : 'known differences' }
BidiComparison >> hasOneDirection: aLine [

	| shownPlaces |
	shownPlaces := (aLine start to: aLine stop) reject: [ :index | self isRemoved: (codePoints at: index) ].
	^ (shownPlaces collect: [ :index | (aLine levelAt: index) odd ] as: Set) size <= 1
]

{ #category : 'known differences' }
BidiComparison >> hasOverriddenPairAt: places types: types [
	"True when a bracket is closed by a later one, and at least one of the two is inside an override. The types are those that rule X1 leaves: ON for a bracket outside overrides."

	| characters openings |
	characters := BidiCharacters current.
	openings := Dictionary new.
	places do: [ :place |
			| codePoint isOverridden |
			codePoint := codePoints at: place.
			isOverridden := (types at: place) ~= ON.
			(characters isBracket: codePoint) ifTrue: [
					(characters identityOfOpening: codePoint)
						ifNotNil: [ :identity | openings at: identity put: (isOverridden or: [ openings at: identity ifAbsent: [ false ] ]) ]
						ifNil: [
								openings
									at: (characters identityOfClosing: codePoint)
									ifPresent: [ :isOpeningOverridden | (isOverridden or: [ isOpeningOverridden ]) ifTrue: [ ^ true ] ] ] ] ].
	^ false
]

{ #category : 'known differences' }
BidiComparison >> isKnownDifferenceFromICU [
	"ICU leaves rule N0 or rule X6a on some characters, and definitions BD14 and BD15 on some brackets: see marksAfterBrackets, overriddenIsolates and overriddenBrackets. True when each difference is at one of them. For a line of one direction ICU answers no levels, so there the line must have one of them."

	| places |
	self paragraph level = level ifFalse: [ ^ false ].
	places := self marksAfterBrackets , self overriddenIsolates , self overriddenBrackets.
	^ self lines allSatisfy: [ :line |
			  (line start to: line stop) allSatisfy: [ :index |
					  | expected |
					  expected := levels at: index.
					  expected
						  ifNil: [
								  (self isRemoved: (codePoints at: index)) or: [
									  (self hasOneDirection: line) or: [ places anySatisfy: [ :place | place between: line start and: line stop ] ] ] ]
						  ifNotNil: [ expected = (line levelAt: index) or: [ places includes: index ] ] ] ]
]

{ #category : 'known differences' }
BidiComparison >> isKnownDifferenceFromPythonBidi [
	"See isReorderedOnlyByRuleL1 and hasContextBeforeIsolate."

	^ self isReorderedOnlyByRuleL1 or: [ self hasContextBeforeIsolate ]
]

{ #category : 'testing' }
BidiComparison >> isRemoved: codePoint [

	^ #( BN LRE RLE LRO RLO PDF ) includes: (BidiCharacters current typeNameOf: codePoint)
]

{ #category : 'known differences' }
BidiComparison >> isReorderedOnlyByRuleL1 [
	"python-bidi does not reorder a line at all when none of its levels is odd before rule L1. In a paragraph from right to left, that rule can still make some odd: those of the separators, and of the white space at the end."

	| paragraph |
	paragraph := self paragraph.
	^ paragraph level = 1 and: [ (paragraph levels allSatisfy: [ :each | each even ]) and: [ paragraph line levels includes: 1 ] ]
]

{ #category : 'accessing' }
BidiComparison >> lines [

	^ self paragraph linesEndingAt: ends allButLast
]

{ #category : 'known differences' }
BidiComparison >> marksAfterBrackets [
	"Answer the places of the nonspacing marks after a bracket. Rule N0 gives them the direction of the bracket. ICU does not do it for each of them."

	| characters afterBracket |
	characters := BidiCharacters current.
	afterBracket := false.
	^ Array streamContents: [ :stream |
			  codePoints withIndexDo: [ :codePoint :index |
					  (self isRemoved: codePoint) ifFalse: [
							  (characters typeOf: codePoint) = NSM
								  ifTrue: [ afterBracket ifTrue: [ stream nextPut: index ] ]
								  ifFalse: [ afterBracket := characters isBracket: codePoint ] ] ] ]
]

{ #category : 'initialization' }
BidiComparison >> numbersIn: aString [
	"An x is nil."

	^ aString substrings collect: [ :each | each = 'x' ifFalse: [ each asInteger ] ]
]

{ #category : 'known differences' }
BidiComparison >> overriddenBrackets [
	"Answer the places that a bracket inside an override can change. The override gives the bracket a direction, so definitions BD14 and BD15 no longer count it as a bracket. ICU still makes a pair with it, and that pair can change each neutral character of the same isolating run sequence."

	| resolver |
	resolver := BidiResolver on: self string level: requestedLevel.
	resolver ruleX1.
	^ Array streamContents: [ :stream |
			  resolver isolatingRunSequences do: [ :sequence |
					  | places |
					  sequence gather.
					  places := (1 to: sequence size) collect: [ :index | sequence positionAt: index ].
					  (self hasOverriddenPairAt: places types: resolver types) ifTrue: [ stream nextPutAll: places ] ] ]
]

{ #category : 'known differences' }
BidiComparison >> overriddenIsolates [
	"Answer the places of the isolate characters inside an override. Rules X5a, X5b and X6a give them the direction of the override. ICU keeps them neutral."

	| resolver |
	resolver := BidiResolver on: self string level: requestedLevel.
	resolver resolve.
	^ (1 to: codePoints size) select: [ :index |
		  ((BidiCharacters current typeOf: (codePoints at: index)) between: LRI and: PDI) and: [ (resolver types at: index) <= R ] ]
]

{ #category : 'accessing' }
BidiComparison >> paragraph [

	^ BidiParagraph on: self string level: requestedLevel
]

{ #category : 'printing' }
BidiComparison >> printOn: aStream [

	super printOn: aStream.
	aStream space.
	codePoints do: [ :each | each printOn: aStream base: 16 nDigits: 4 ] separatedBy: [ aStream space ]
]

{ #category : 'initialization' }
BidiComparison >> setFields: fields [

	codePoints := self codePointsIn: fields first.
	requestedLevel := fields second = '-' ifFalse: [ fields second asInteger ].
	level := fields third asInteger.
	ends := self numbersIn: fields fourth.
	levels := self numbersIn: fields fifth.
	order := self numbersIn: (fields at: 6).
	shown := self codePointsIn: (fields at: 7)
]

{ #category : 'accessing' }
BidiComparison >> string [

	^ codePoints collect: [ :each | each asCharacter ] as: String
]

{ #category : 'accessing' }
BidiComparison >> visualOrderOf: lines [
	"Leave out the characters that rule X9 removes: Unicode gives them no place, so each program has its own."

	^ (lines flatCollect: [ :line | line visualOrder ] as: Array) reject: [ :index | self isRemoved: (codePoints at: index) ]
]

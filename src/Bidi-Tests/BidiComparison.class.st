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
BidiComparison >> hasOneDirection: aLine [

	| shownPlaces |
	shownPlaces := (aLine start to: aLine stop) reject: [ :index | self isRemoved: (codePoints at: index) ].
	^ (shownPlaces collect: [ :index | (aLine levelAt: index) odd ] as: Set) size <= 1
]

{ #category : 'known differences' }
BidiComparison >> isKnownDifferenceFromICU [
	"ICU leaves rule N0 or rule X6a on some characters: see marksAfterBrackets and overriddenIsolates. True when each difference is at one of them. For a line of one direction ICU answers no levels, so there the line must have one of them."

	| places |
	self paragraph level = level ifFalse: [ ^ false ].
	places := self marksAfterBrackets , self overriddenIsolates.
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
	"python-bidi does not reorder a line at all when none of its levels is odd before rule L1. In a paragraph from right to left, that rule can still make some odd: those of the separators, and of the white space at the end."

	| paragraph |
	paragraph := self paragraph.
	^ paragraph level = 1 and: [ (paragraph levels allSatisfy: [ :each | each even ]) and: [ paragraph line levels includes: 1 ] ]
]

{ #category : 'testing' }
BidiComparison >> isRemoved: codePoint [

	^ #( BN LRE RLE LRO RLO PDF ) includes: (BidiCharacters current typeNameOf: codePoint)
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

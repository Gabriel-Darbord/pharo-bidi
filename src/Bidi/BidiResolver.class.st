"
I find the levels of one paragraph, by the rules P2 to I2 of the Unicode Bidirectional Algorithm, UAX #9. An even level is from left to right and an odd one from right to left, and a higher level is inside a lower one.

I have one method for each rule from P2 to X10, with its name: `ruleP2`, `ruleX5c:` and so on. Read them with section 3.3 of https://www.unicode.org/reports/tr9/ beside. The rules after X10 are in `BidiIsolatingRunSequence`. Those for a line, L1 to L4, are in `BidiLine`.

```smalltalk
| resolver |
resolver := BidiResolver on: 'I have 3 ', (String withAll: (#( 16r5D0 16r5D1 ) collect: [ :each | each asCharacter ])) level: nil.
resolver resolve.
resolver paragraphLevel. ""0""
resolver levels. ""#[0 0 0 0 0 0 0 0 0 1 1]""
```

Use `BidiParagraph` to ask for levels: it does not call me for a text that has no character from right to left.

The rules speak of characters that rule X9 removes. I keep them, because a place in the string must have a place on the line, and do as section 5.2 of UAX #9 says: at the end they take the level of the character before them.

Instance variables
- `string` and `offset`: the character at index 1 of my paragraph is at `offset + 1` in the string.
- `originalTypes`: the types that Unicode gives to the characters.
- `types`: the types after rules X1 to X8, in which an override has changed some.
- `stack` and `status`: the directional status stack, and its last entry.
- `overflowIsolates`, `overflowEmbeddings`, `validIsolates`: the three counters of rule X1.
- `isolateDirections`: for each FSI, the first strong type inside it, or 0.
"
Class {
	#name : 'BidiResolver',
	#superclass : 'Object',
	#instVars : [
		'string',
		'offset',
		'originalTypes',
		'types',
		'levels',
		'paragraphLevel',
		'stack',
		'status',
		'overflowIsolates',
		'overflowEmbeddings',
		'validIsolates',
		'isolateDirections'
	],
	#classVars : [
		'ExplicitRules'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Algorithm',
	#package : 'Bidi',
	#tag : 'Algorithm'
}

{ #category : 'class initialization' }
BidiResolver class >> initialize [
	"The rule for each type, in the order of the types."

	| rules |
	rules := Dictionary newFromPairs:
		         #( RLE ruleX2: LRE ruleX3: RLO ruleX4: LRO ruleX5: RLI ruleX5a: LRI ruleX5b: FSI ruleX5c: PDI ruleX6a: PDF ruleX7:
		            B ruleX8: ).
	ExplicitRules := BidiTypes typeNames collect: [ :each | rules at: each asSymbol ifAbsent: [ #ruleX6: ] ]
]

{ #category : 'accessing' }
BidiResolver class >> maximumDepth [
	"The max_depth of definition BD2."

	^ 125
]

{ #category : 'instance creation' }
BidiResolver class >> on: aString from: start types: aByteArray level: anIntegerOrNil [
	"The paragraph begins at `start` in the string, and has as many characters as there are types."

	^ self new
		  setString: aString
		  from: start
		  types: aByteArray
		  level: anIntegerOrNil
]

{ #category : 'instance creation' }
BidiResolver class >> on: aString level: anIntegerOrNil [
	"Take the whole string as one paragraph. When the level is nil, rules P2 and P3 find it."

	^ self
		  on: aString
		  from: 1
		  types: (BidiCharacters current typesOf: aString from: 1 to: aString size)
		  level: anIntegerOrNil
]

{ #category : 'resolving' }
BidiResolver >> apply: aRule to: aSequence [

	aSequence perform: aRule
]

{ #category : 'accessing' }
BidiResolver >> codePointAt: index [

	^ (string at: offset + index) asInteger
]

{ #category : 'explicit levels' }
BidiResolver >> embedAt: index level: aLevel override: aType [
	"Rules X2 to X5: begin an embedding or an override, unless it is too deep."

	levels at: index put: status level.
	(self isValidLevel: aLevel)
		ifTrue: [ self pushLevel: aLevel override: aType isIsolate: false ]
		ifFalse: [ overflowIsolates = 0 ifTrue: [ overflowEmbeddings := overflowEmbeddings + 1 ] ]
]

{ #category : 'resolving' }
BidiResolver >> implicitRules [

	^ #( ruleW1 ruleW2 ruleW3 ruleW4 ruleW5 ruleW6 ruleW7 ruleN0 ruleN1 ruleN2 ruleI1 ruleI2 )
]

{ #category : 'explicit levels' }
BidiResolver >> isValidLevel: aLevel [

	^ aLevel <= self class maximumDepth and: [ overflowIsolates = 0 and: [ overflowEmbeddings = 0 ] ]
]

{ #category : 'explicit levels' }
BidiResolver >> isolateAt: index level: aLevel [
	"Rules X5a and X5b: begin an isolate, unless it is too deep."

	levels at: index put: status level.
	self overrideTypeAt: index.
	(self isValidLevel: aLevel)
		ifTrue: [
				validIsolates := validIsolates + 1.
				self pushLevel: aLevel override: nil isIsolate: true ]
		ifFalse: [ overflowIsolates := overflowIsolates + 1 ]
]

{ #category : 'explicit levels' }
BidiResolver >> isolateDirections [
	"Rule X5c asks rule P2 for the inside of each FSI. This answers for all of them in one pass, so that isolates in isolates are not read again and again. A strong type counts for the innermost isolate that is open, and for no other."

	| open |
	isolateDirections ifNotNil: [ ^ isolateDirections ].
	isolateDirections := ByteArray new: originalTypes size.
	open := OrderedCollection new.
	originalTypes withIndexDo: [ :type :index |
			type <= AL ifTrue: [
				(open isNotEmpty and: [ (isolateDirections at: open last) = 0 ]) ifTrue: [ isolateDirections at: open last put: type ] ].
			(type between: LRI and: FSI) ifTrue: [ open addLast: index ].
			(type = PDI and: [ open isNotEmpty ]) ifTrue: [ open removeLast ] ].
	^ isolateDirections
]

{ #category : 'isolating run sequences' }
BidiResolver >> isolatingRunSequences [
	"BD13 and rule X10. When a run ends with an isolate initiator and the isolate ends later, the run that begins with the PDI goes on with the same sequence. `pending` holds the sequences that wait for their PDI: isolates are inside each other, so it is always the last one that goes on.
	sos and eos come from the higher of the two levels at an end of the sequence. A sequence that still waits at the end of the paragraph takes the level of the paragraph."

	| sequences pending previous previousLevel |
	sequences := OrderedCollection new.
	pending := OrderedCollection new.
	previousLevel := paragraphLevel.
	self levelRuns pairsDo: [ :start :stop |
			| level edge sequence |
			level := levels at: start.
			edge := self typeOfLevel: (level max: previousLevel).
			previous ifNotNil: [ previous eos: edge ].
			sequence := ((originalTypes at: start) = PDI and: [ pending isNotEmpty ])
				            ifTrue: [ pending removeLast ]
				            ifFalse: [ sequences addLast: (BidiIsolatingRunSequence on: self level: level sos: edge) ].
			sequence addRunFrom: start to: stop.
			previous := ((originalTypes at: stop) between: LRI and: FSI)
				            ifTrue: [
						            pending addLast: sequence.
						            nil ]
				            ifFalse: [ sequence ].
			previousLevel := level ].
	previous ifNotNil: [ pending addLast: previous ].
	pending do: [ :each | each eos: (self typeOfLevel: (each level max: paragraphLevel)) ].
	^ sequences
]

{ #category : 'accessing' }
BidiResolver >> levelAt: index put: aLevel [

	levels at: index put: aLevel
]

{ #category : 'isolating run sequences' }
BidiResolver >> levelRuns [
	"BD7: answer the first and the last place of each part of the paragraph that has only one level, one after the other in one list. The characters that rule X9 removes do not end a run."

	| start last |
	start := last := nil.
	^ Array streamContents: [ :runs |
			  originalTypes withIndexDo: [ :type :index |
					  (self ruleX9: type) ifFalse: [
							  start ifNil: [ start := index ].
							  (levels at: index) = (levels at: start) ifFalse: [
									  runs
										  nextPut: start;
										  nextPut: last.
									  start := index ].
							  last := index ] ].
			  start ifNotNil: [
					  runs
						  nextPut: start;
						  nextPut: last ] ]
]

{ #category : 'accessing' }
BidiResolver >> levels [

	^ levels
]

{ #category : 'explicit levels' }
BidiResolver >> overrideTypeAt: index [

	status override ifNotNil: [ :type | types at: index put: type ]
]

{ #category : 'accessing' }
BidiResolver >> paragraphLevel [

	^ paragraphLevel
]

{ #category : 'explicit levels' }
BidiResolver >> popStatus [

	stack removeLast.
	status := stack last
]

{ #category : 'explicit levels' }
BidiResolver >> pushLevel: aLevel override: aType isIsolate: aBoolean [

	status := stack addLast: (BidiDirectionalStatus level: aLevel override: aType isIsolate: aBoolean)
]

{ #category : 'resolving' }
BidiResolver >> resolve [

	self
		ruleX1;
		ruleX10;
		resolveRemovedCharacters
]

{ #category : 'resolving' }
BidiResolver >> resolveRemovedCharacters [
	"A character that rule X9 removes takes the level of the one before it, as section 5.2 says."

	| level |
	level := paragraphLevel.
	1 to: levels size do: [ :index |
			(self ruleX9: (originalTypes at: index))
				ifTrue: [ levels at: index put: level ]
				ifFalse: [ level := levels at: index ] ]
]

{ #category : 'rules - paragraph level' }
BidiResolver >> ruleP2 [
	"Answer the first strong type of the paragraph that is not inside an isolate, or nil. An isolate that no PDI ends goes to the end of the paragraph."

	| depth |
	depth := 0.
	originalTypes do: [ :type |
			(type <= AL and: [ depth = 0 ]) ifTrue: [ ^ type ].
			(type between: LRI and: FSI) ifTrue: [ depth := depth + 1 ].
			(type = PDI and: [ depth > 0 ]) ifTrue: [ depth := depth - 1 ] ].
	^ nil
]

{ #category : 'rules - paragraph level' }
BidiResolver >> ruleP3 [
	"The level is 1 when the paragraph begins with R or AL, and otherwise 0."

	| strong |
	strong := self ruleP2.
	^ (strong = R or: [ strong = AL ])
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX1 [
	"Give each character its embedding level. The rule for a character depends on its type. A paragraph without formatting characters has only one level here."

	levels := ByteArray new: originalTypes size withAll: paragraphLevel.
	(originalTypes anySatisfy: [ :type | type >= LRI ]) ifFalse: [ ^ self ].
	types := originalTypes copy.
	stack := OrderedCollection new.
	self pushLevel: paragraphLevel override: nil isIsolate: false.
	overflowIsolates := overflowEmbeddings := validIsolates := 0.
	originalTypes withIndexDo: [ :type :index | self perform: (ExplicitRules at: type) with: index ]
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX10 [
	"Apply the rules that are left to each isolating run sequence."

	self isolatingRunSequences do: [ :sequence |
			sequence gather.
			self implicitRules do: [ :rule | self apply: rule to: sequence ] ]
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX2: index [
	"RLE"

	self embedAt: index level: status nextOddLevel override: nil
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX3: index [
	"LRE"

	self embedAt: index level: status nextEvenLevel override: nil
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX4: index [
	"RLO"

	self embedAt: index level: status nextOddLevel override: R
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX5: index [
	"LRO"

	self embedAt: index level: status nextEvenLevel override: L
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX5a: index [
	"RLI"

	self isolateAt: index level: status nextOddLevel
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX5b: index [
	"LRI"

	self isolateAt: index level: status nextEvenLevel
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX5c: index [
	"FSI is an RLI when the first strong type inside it is R or AL, and otherwise an LRI."

	self isolateDirections.
	((isolateDirections at: index) between: R and: AL)
		ifTrue: [ self ruleX5a: index ]
		ifFalse: [ self ruleX5b: index ]
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX6: index [
	"All other types. BN gets a level here too, but keeps its type, as section 5.2 says."

	levels at: index put: status level.
	(originalTypes at: index) = BN ifFalse: [ self overrideTypeAt: index ]
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX6a: index [
	"PDI ends the isolate that it matches, and the embeddings inside it. The matching character that began the isolate has the same level as the PDI."

	overflowIsolates > 0
		ifTrue: [ overflowIsolates := overflowIsolates - 1 ]
		ifFalse: [
				validIsolates > 0 ifTrue: [
						overflowEmbeddings := 0.
						[ status isIsolate ] whileFalse: [ self popStatus ].
						self popStatus.
						validIsolates := validIsolates - 1 ] ].
	levels at: index put: status level.
	self overrideTypeAt: index
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX7: index [
	"PDF ends the embedding or override that it matches, if any. It cannot end one that is outside the isolate around the PDF."

	overflowIsolates = 0 ifTrue: [
			overflowEmbeddings > 0
				ifTrue: [ overflowEmbeddings := overflowEmbeddings - 1 ]
				ifFalse: [ (status isIsolate or: [ stack size < 2 ]) ifFalse: [ self popStatus ] ] ].
	levels at: index put: status level
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX8: index [
	"The end of the paragraph is in no embedding, override or isolate."

	levels at: index put: paragraphLevel
]

{ #category : 'rules - explicit levels' }
BidiResolver >> ruleX9: aType [
	"Answer whether the characters of this type are removed: RLE, LRE, RLO, LRO, PDF and BN. The rules after this one do as if they were not there."

	^ aType = BN or: [ aType >= LRE ]
]

{ #category : 'initialization' }
BidiResolver >> setString: aString from: start types: aByteArray level: anIntegerOrNil [

	string := aString.
	offset := start - 1.
	originalTypes := aByteArray.
	types := aByteArray.
	paragraphLevel := anIntegerOrNil ifNil: [ self ruleP3 ]
]

{ #category : 'private' }
BidiResolver >> typeOfLevel: aLevel [

	^ aLevel even
		  ifTrue: [ L ]
		  ifFalse: [ R ]
]

{ #category : 'accessing' }
BidiResolver >> types [
	"Answer the types after the rules X1 to X8."

	^ types
]

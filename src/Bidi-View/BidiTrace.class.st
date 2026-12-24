"
I tell how the algorithm came to the level of one character: which rules changed its type, and which rule gave it its level.

```smalltalk
| traces |
traces := BidiTrace allFor: (BidiParagraph rightToLeftOn: 'a 1').
traces first levelRule. ""'I2'""
traces last stepsString. ""'W7 EN→L, I2 1→2'""
```

The inspector shows me for each character of a `BidiParagraph`, in the pane Levels. The names of the rules are those of https://www.unicode.org/reports/tr9/.
"
Class {
	#name : 'BidiTrace',
	#superclass : 'Object',
	#instVars : [
		'index',
		'character',
		'type',
		'level',
		'levelRule',
		'steps',
		'visualIndex'
	],
	#category : 'Bidi-View-Inspector',
	#package : 'Bidi-View',
	#tag : 'Inspector'
}

{ #category : 'instance creation' }
BidiTrace class >> allFor: aParagraph [
	"Answer a trace for each character, for the whole paragraph on one line."

	^ self allForLine: aParagraph line
]

{ #category : 'instance creation' }
BidiTrace class >> allForLine: aLine [
	"Answer a trace for each character of the line. Its level is the one after rule L1."

	| paragraph resolver |
	paragraph := aLine paragraph.
	resolver := paragraph newResolver: BidiTracingResolver level: paragraph level.
	resolver resolve.
	^ (aLine start to: aLine stop) collect: [ :place |
			  (resolver traces at: place - paragraph start + 1)
				  putInLine: aLine at: place;
				  yourself ]
]

{ #category : 'instance creation' }
BidiTrace class >> index: anInteger character: aCharacter type: aType [

	^ self new setIndex: anInteger character: aCharacter type: aType
]

{ #category : 'initialization' }
BidiTrace >> addStep: aRuleName from: before to: after [

	steps addLast: ('{1} {2}→{3}' format: {
				 aRuleName.
				 before.
				 after })
]

{ #category : 'accessing' }
BidiTrace >> character [

	^ character
]

{ #category : 'accessing' }
BidiTrace >> codePointString [

	^ 'U+' , (character asInteger printPaddedWith: $0 to: 4 base: 16)
]

{ #category : 'accessing' }
BidiTrace >> index [
	"Answer the place of the character in the string."

	^ index
]

{ #category : 'accessing' }
BidiTrace >> label [
	"Answer the character, or its name when it is not drawn."

	^ ((BidiMarkFinder on: character asString) marks collect: [ :each | each name ])
		  ifEmpty: [
				  character isSeparator
					  ifTrue: [ '' ]
					  ifFalse: [ character asString ] ]
		  ifNotEmpty: [ :names | names first ]
]

{ #category : 'accessing' }
BidiTrace >> level [

	^ level
]

{ #category : 'initialization' }
BidiTrace >> level: anInteger by: aRuleName [

	level := anInteger.
	levelRule := aRuleName
]

{ #category : 'accessing' }
BidiTrace >> levelRule [
	"Answer the name of the rule that gave the level, the last one that changed it."

	^ levelRule
]

{ #category : 'printing' }
BidiTrace >> printOn: aStream [

	aStream
		print: index;
		space;
		nextPutAll: self codePointString;
		space;
		nextPutAll: self typeName;
		nextPutAll: ' level ';
		print: level;
		nextPutAll: ' by ';
		nextPutAll: levelRule
]

{ #category : 'initialization' }
BidiTrace >> putInLine: aLine at: place [

	| levelOnLine |
	index := place.
	visualIndex := aLine visualIndexOf: place.
	levelOnLine := aLine levelAt: place.
	levelOnLine = level ifTrue: [ ^ self ].
	self addStep: 'L1' from: level printString to: levelOnLine printString.
	self level: levelOnLine by: 'L1'
]

{ #category : 'initialization' }
BidiTrace >> setIndex: anInteger character: aCharacter type: aType [

	index := anInteger.
	character := aCharacter.
	type := aType.
	steps := OrderedCollection new
]

{ #category : 'accessing' }
BidiTrace >> stepsString [
	"Answer what each rule changed, in the order of the rules."

	^ String streamContents: [ :stream | steps do: [ :each | stream nextPutAll: each ] separatedBy: [ stream nextPutAll: ', ' ] ]
]

{ #category : 'accessing' }
BidiTrace >> typeName [

	^ BidiTypes nameOf: type
]

{ #category : 'accessing' }
BidiTrace >> visualIndex [

	^ visualIndex
]

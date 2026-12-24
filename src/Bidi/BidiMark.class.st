"
I am one character of a string that nobody sees. A `BidiMarkFinder` makes me.

There are three kinds:

- `isExplicit`: LRE, RLE, LRO, RLO, LRI, RLI, FSI, and PDF and PDI that end them. They change the order of all the text up to their end. These are the marks of the attacks ""Trojan Source"".
- `isImplicit`: LRM, RLM and ALM. Each acts as an invisible letter with a direction.
- The others, such as ZERO WIDTH SPACE, change no order. They make two different names look the same.

```smalltalk
| mark |
mark := (BidiMarkFinder on: 'user ' , 16r202E asCharacter asString , 'nimda') marks first.
mark index. ""6""
mark name. ""'RLO'""
mark isTerminated. ""false""
```
"
Class {
	#name : 'BidiMark',
	#superclass : 'Object',
	#instVars : [
		'index',
		'codePoint',
		'type',
		'closingIndex'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Safety',
	#package : 'Bidi',
	#tag : 'Safety'
}

{ #category : 'instance creation' }
BidiMark class >> index: anInteger codePoint: aCodePoint type: aType [

	^ self new setIndex: anInteger codePoint: aCodePoint type: aType
]

{ #category : 'accessing' }
BidiMark class >> namesOfOthers [
	"The short names that the standard gives to some characters that have no direction."

	^ Dictionary newFromPairs:
		  #( 16r00AD SHY 16r034F CGJ 16r061C ALM 16r200B ZWSP 16r200C ZWNJ 16r200D ZWJ 16r200E LRM 16r200F RLM 16r2060 WJ 16rFEFF
		     ZWNBSP )
]

{ #category : 'accessing' }
BidiMark >> character [

	^ codePoint asCharacter
]

{ #category : 'accessing' }
BidiMark >> closingIndex [
	"Answer the place of the PDF or PDI where my effect ends, or nil."

	^ closingIndex
]

{ #category : 'accessing' }
BidiMark >> closingIndex: anInteger [

	closingIndex := anInteger
]

{ #category : 'accessing' }
BidiMark >> codePoint [

	^ codePoint
]

{ #category : 'accessing' }
BidiMark >> index [
	"Answer my place in the string."

	^ index
]

{ #category : 'testing' }
BidiMark >> isClosing [
	"PDF or PDI"

	^ type = PDF or: [ type = PDI ]
]

{ #category : 'testing' }
BidiMark >> isDirectional [

	^ self isExplicit or: [ self isImplicit ]
]

{ #category : 'testing' }
BidiMark >> isExplicit [

	^ type >= LRI
]

{ #category : 'testing' }
BidiMark >> isImplicit [
	"LRM, RLM or ALM"

	^ type <= AL and: [ #( 16r061C 16r200E 16r200F ) includes: codePoint ]
]

{ #category : 'testing' }
BidiMark >> isInitiator [
	"LRE, RLE, LRO, RLO, LRI, RLI or FSI: a mark that needs an end."

	^ self isExplicit and: [ self isClosing not ]
]

{ #category : 'testing' }
BidiMark >> isIsolateInitiator [

	^ type between: LRI and: FSI
]

{ #category : 'testing' }
BidiMark >> isTerminated [
	"Answer whether my effect ends before the end of the paragraph. A mark that needs no end is always terminated."

	^ self isInitiator not or: [ closingIndex isNotNil ]
]

{ #category : 'accessing' }
BidiMark >> name [
	"Answer the short name of the standard, such as RLO, or the code point when there is none."

	self isExplicit ifTrue: [ ^ BidiTypes nameOf: type ].
	^ self class namesOfOthers at: codePoint ifAbsent: [
			  (codePoint between: 16rFE00 and: 16rFE0F)
				  ifTrue: [ 'VS' , (codePoint - 16rFDFF) printString ]
				  ifFalse: [ 'U+' , (codePoint printPaddedWith: $0 to: 4 base: 16) ] ]
]

{ #category : 'printing' }
BidiMark >> printOn: aStream [

	aStream
		nextPutAll: self name;
		nextPutAll: ' at ';
		print: index
]

{ #category : 'initialization' }
BidiMark >> setIndex: anInteger codePoint: aCodePoint type: aType [

	index := anInteger.
	codePoint := aCodePoint.
	type := aType
]

{ #category : 'accessing' }
BidiMark >> type [

	^ type
]

"
I am an opening bracket, and the closing bracket that makes a pair with it when there is one: definition BD16 of UAX #9. `opening` and `closing` are places in an isolating run sequence, and `identity` says which closing bracket fits.

I also know which strong types are between the two, for rule N0. The sequence tells me while it looks for the pairs, so that rule N0 does not read again what is between the brackets.

```smalltalk
| pair |
pair := BidiBracketPair opening: 3 identity: $) asInteger.
pair isPaired. ""false""
pair closing: 7.
pair isPaired. ""true""
pair hasStrong. ""false""
```
"
Class {
	#name : 'BidiBracketPair',
	#superclass : 'Object',
	#instVars : [
		'opening',
		'closing',
		'identity',
		'hasLeft',
		'hasRight'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Algorithm',
	#package : 'Bidi',
	#tag : 'Algorithm'
}

{ #category : 'instance creation' }
BidiBracketPair class >> opening: anInteger identity: codePoint [

	^ self new setOpening: anInteger identity: codePoint
]

{ #category : 'strong types' }
BidiBracketPair >> addStrong: aType [

	aType = L
		ifTrue: [ hasLeft := true ]
		ifFalse: [ hasRight := true ]
]

{ #category : 'strong types' }
BidiBracketPair >> addStrongsOf: aPair [
	"What is between the brackets of the other pair is between mine too."

	aPair hasLeft ifTrue: [ hasLeft := true ].
	aPair hasRight ifTrue: [ hasRight := true ]
]

{ #category : 'accessing' }
BidiBracketPair >> closing [

	^ closing
]

{ #category : 'accessing' }
BidiBracketPair >> closing: anInteger [

	closing := anInteger
]

{ #category : 'testing' }
BidiBracketPair >> hasLeft [

	^ hasLeft
]

{ #category : 'testing' }
BidiBracketPair >> hasRight [

	^ hasRight
]

{ #category : 'testing' }
BidiBracketPair >> hasStrong [

	^ hasLeft or: [ hasRight ]
]

{ #category : 'testing' }
BidiBracketPair >> hasStrong: aType [

	^ aType = L
		  ifTrue: [ hasLeft ]
		  ifFalse: [ hasRight ]
]

{ #category : 'accessing' }
BidiBracketPair >> identity [

	^ identity
]

{ #category : 'initialization' }
BidiBracketPair >> initialize [

	super initialize.
	hasLeft := hasRight := false
]

{ #category : 'testing' }
BidiBracketPair >> isPaired [

	^ closing isNotNil
]

{ #category : 'accessing' }
BidiBracketPair >> opening [

	^ opening
]

{ #category : 'initialization' }
BidiBracketPair >> setOpening: anInteger identity: codePoint [

	opening := anInteger.
	identity := codePoint
]

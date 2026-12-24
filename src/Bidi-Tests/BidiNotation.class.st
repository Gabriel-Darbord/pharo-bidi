"
I read and write a text in the way the examples of UAX #9 do: a capital letter stands for a letter from right to left. So a test can be read by someone who reads no Hebrew.

```smalltalk
BidiNotation encode: (BidiParagraph on: (BidiNotation decode: 'car means CAR.')) line visualString. ""'car means RAC.'""
```

`{` stands for RIGHT-TO-LEFT ISOLATE, `<` for LEFT-TO-RIGHT ISOLATE, `}` for the end of an isolate, `~` for RIGHT-TO-LEFT MARK and `*` for a mark that sits on the letter before it.
"
Class {
	#name : 'BidiNotation',
	#superclass : 'Object',
	#category : 'Bidi-Tests-Support',
	#package : 'Bidi-Tests',
	#tag : 'Support'
}

{ #category : 'converting' }
BidiNotation class >> decode: aString [

	^ aString collect: [ :each | self decodeCharacter: each ] as: String
]

{ #category : 'converting' }
BidiNotation class >> decodeCharacter: aCharacter [

	(aCharacter between: $A and: $Z) ifTrue: [ ^ (16r5D0 + aCharacter asInteger - $A asInteger) asCharacter ].
	^ (self marks at: aCharacter ifAbsent: [ ^ aCharacter ]) asCharacter
]

{ #category : 'converting' }
BidiNotation class >> encode: aString [

	^ aString collect: [ :each | self encodeCharacter: each ] as: String
]

{ #category : 'converting' }
BidiNotation class >> encodeCharacter: aCharacter [

	(aCharacter asInteger between: 16r5D0 and: 16r5E9) ifTrue: [ ^ ($A asInteger + aCharacter asInteger - 16r5D0) asCharacter ].
	^ self marks keyAtValue: aCharacter asInteger ifAbsent: [ aCharacter ]
]

{ #category : 'accessing' }
BidiNotation class >> marks [

	^ Dictionary newFromPairs: { ${. 16r2067. $<. 16r2066. $}. 16r2069. $~. 16r200F. $*. 16r5B8 }
]

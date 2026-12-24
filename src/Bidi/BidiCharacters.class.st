"
I know the characters: their types, the pairs of brackets, the mirrored characters, and the characters that are not drawn. There is one of me, `BidiCharacters current`, made from `BidiData` when it is first asked for.

```smalltalk
| characters |
characters := BidiCharacters current.
characters typeNameOf: $a. ""#L""
characters typeNameOf: 16r5D0 asCharacter. ""#R""
characters isMirrored: $(. ""true""
characters mirrorOf: $(. ""$)""
characters isHidden: 16r200F asCharacter. ""true""
```

A character that Unicode calls mirrored may have no character that looks like its mirror, such as the integral sign. Then `mirrorOf:` answers nil, and only a font can give the glyph.

I keep one byte for each code point: its type in the low bits, and three flags. The code points are cut into blocks of 256, and equal blocks are kept once: `blockStarts` says where the block of a code point begins in `values`.
"
Class {
	#name : 'BidiCharacters',
	#superclass : 'Object',
	#instVars : [
		'blockStarts',
		'values',
		'mirrors',
		'openings',
		'closings'
	],
	#classVars : [
		'BracketFlag',
		'HiddenFlag',
		'MirroredFlag',
		'TypeMask'
	],
	#pools : [
		'BidiTypes'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Bidi-Data',
	#package : 'Bidi',
	#tag : 'Data'
}

{ #category : 'accessing' }
BidiCharacters class >> bracketFlag [

	^ BracketFlag
]

{ #category : 'accessing' }
BidiCharacters class >> current [

	^ current ifNil: [ current := self readFrom: BidiData unpackedBytes readStream ]
]

{ #category : 'accessing' }
BidiCharacters class >> hiddenFlag [

	^ HiddenFlag
]

{ #category : 'class initialization' }
BidiCharacters class >> initialize [

	TypeMask := 2r11111.
	BracketFlag := 2r100000.
	MirroredFlag := 2r1000000.
	HiddenFlag := 2r10000000.
	self reset
]

{ #category : 'accessing' }
BidiCharacters class >> mirroredFlag [

	^ MirroredFlag
]

{ #category : 'instance creation' }
BidiCharacters class >> readFrom: aStream [

	^ self new setFrom: aStream
]

{ #category : 'class initialization' }
BidiCharacters class >> reset [
	"Free the tables. The next question makes them again from BidiData."

	current := nil
]

{ #category : 'initialization' }
BidiCharacters >> addBracket: opening closedBy: closing [
	"BD16: U+232A and U+3009 are the same bracket for the pairs. Unicode will not add another such case."

	| identity |
	identity := closing = 16r232A
		            ifTrue: [ 16r3009 ]
		            ifFalse: [ closing ].
	openings at: opening put: identity.
	closings at: closing put: identity
]

{ #category : 'brackets' }
BidiCharacters >> identityOfClosing: codePoint [
	"Answer what identifies the pair that this closing bracket ends, or nil when it is not a closing bracket."

	^ closings at: codePoint ifAbsent: [ nil ]
]

{ #category : 'brackets' }
BidiCharacters >> identityOfOpening: codePoint [
	"Answer what identifies the pair that this opening bracket begins, or nil when it is not an opening bracket."

	^ openings at: codePoint ifAbsent: [ nil ]
]

{ #category : 'brackets' }
BidiCharacters >> isBracket: codePoint [

	^ (self valueAt: codePoint) anyMask: BracketFlag
]

{ #category : 'testing' }
BidiCharacters >> isHidden: aCharacter [
	"Answer whether the character is not drawn: the direction marks, the ends of paragraphs, the control characters, and what Unicode calls Default_Ignorable_Code_Point, such as a joiner. A shaping engine still needs some of them."

	^ (self valueAt: aCharacter asInteger) anyMask: HiddenFlag
]

{ #category : 'mirroring' }
BidiCharacters >> isMirrored: aCharacter [
	"Answer whether a mirrored glyph shows the character in a text from right to left: Bidi_Mirrored."

	^ (self valueAt: aCharacter asInteger) anyMask: MirroredFlag
]

{ #category : 'testing' }
BidiCharacters >> isParagraphSeparator: aCharacter [
	"Answer whether the character ends a paragraph: Bidi_Class B, such as a line feed."

	^ ((self valueAt: aCharacter asInteger) bitAnd: TypeMask) = B
]

{ #category : 'mirroring' }
BidiCharacters >> mirrorOf: aCharacter [
	"Answer the character that looks like the mirror of this one, Bidi_Mirroring_Glyph, or nil."

	^ (mirrors at: aCharacter asInteger ifAbsent: [ ^ nil ]) asCharacter
]

{ #category : 'initialization' }
BidiCharacters >> setFrom: aStream [

	| lengths runValues mirroredCodePoint opening |
	lengths := BidiData readIntegersFrom: aStream.
	runValues := lengths collect: [ :each | BidiData readIntegerFrom: aStream ].
	self setRunLengths: lengths values: runValues.
	mirrors := Dictionary new.
	mirroredCodePoint := 0.
	(BidiData readIntegerFrom: aStream) timesRepeat: [
			mirroredCodePoint := mirroredCodePoint + (BidiData readIntegerFrom: aStream).
			mirrors at: mirroredCodePoint put: (mirroredCodePoint bitXor: (BidiData readIntegerFrom: aStream)) ].
	openings := Dictionary new.
	closings := Dictionary new.
	opening := 0.
	(BidiData readIntegersFrom: aStream) do: [ :distance |
			opening := opening + distance.
			self addBracket: opening closedBy: (mirrors at: opening) ]
]

{ #category : 'initialization' }
BidiCharacters >> setRunLengths: lengths values: runValues [
	"Cut the runs into blocks of 256 code points, and keep each different block once."

	| all start startsOfBlocks |
	all := ByteArray new: 16r110000.
	start := 1.
	lengths with: runValues do: [ :length :value |
			all from: start to: start + length - 1 put: value.
			start := start + length ].
	startsOfBlocks := Dictionary new.
	values := ByteArray streamContents: [ :stream |
			          blockStarts := (1 to: all size by: 256) collect: [ :first |
					                         | block |
					                         block := all copyFrom: first to: first + 255.
					                         startsOfBlocks at: block ifAbsentPut: [
							                         stream nextPutAll: block.
							                         stream position - 255 ] ] ]
]

{ #category : 'accessing' }
BidiCharacters >> typeNameOf: aCharacter [
	"Answer the value of Bidi_Class: L, R, AL, EN and so on."

	^ BidiTypes nameOf: (self typeOf: aCharacter)
]

{ #category : 'accessing' }
BidiCharacters >> typeOf: aCharacter [

	^ (self valueAt: aCharacter asInteger) bitAnd: TypeMask
]

{ #category : 'accessing' }
BidiCharacters >> typesOf: aString from: start to: stop [
	"Answer the types of these characters in a ByteArray."

	| types |
	types := ByteArray new: stop - start + 1.
	1 to: types size do: [ :index |
	types at: index put: ((self valueAt: (aString at: start + index - 1) asInteger) bitAnd: TypeMask) ].
	^ types
]

{ #category : 'accessing' }
BidiCharacters >> valueAt: codePoint [
	"Answer the type and the flags in one integer. Pharo can make characters beyond the last code point of Unicode: they are as unassigned ones."

	codePoint > 16r10FFFF ifTrue: [ ^ L ].
	^ values at: (blockStarts at: (codePoint bitShift: -8) + 1) + (codePoint bitAnd: 255)
]

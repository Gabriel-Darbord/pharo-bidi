"
I compare what `BidiCharacters` answers with the files of the Unicode Character Database, for every code point, and check that the generated methods of `BidiData` come from the files in the repository.
"
Class {
	#name : 'BidiDataTest',
	#superclass : 'TestCase',
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiDataTest >> codePointsOf: aField [

	| ends |
	ends := aField splitOn: '..'.
	^ (Integer readFrom: ends first base: 16) to: (Integer readFrom: ends last base: 16)
]

{ #category : 'accessing' }
BidiDataTest >> linesOf: aFileName [
	"Answer the fields of each line of data, read here in another way than the generator does."

	^ (BidiDataFiles directory / aFileName) contents lines
		  reject: [ :line | line isEmpty or: [ line first = $# ] ]
		  thenCollect: [ :line | ((line copyUpTo: $#) splitOn: $;) collect: [ :field | field trimBoth ] ]
]

{ #category : 'tests' }
BidiDataTest >> testAMirroredCharacterCanHaveNoMirror [

	| integral |
	integral := 16r222B asCharacter.
	self assert: (BidiCharacters current isMirrored: integral).
	self assert: (BidiCharacters current mirrorOf: integral) isNil
]

{ #category : 'tests' }
BidiDataTest >> testBracketsAreThoseOfTheFile [

	| characters lines |
	characters := BidiCharacters current.
	lines := self linesOf: 'BidiBrackets.txt'.
	self assert: lines size equals: 130.
	lines do: [ :fields |
			| codePoint other |
			codePoint := (self codePointsOf: fields first) first.
			other := (self codePointsOf: fields second) first.
			self assert: (characters isBracket: codePoint).
			self assert: (characters typeOf: codePoint) equals: ON.
			self assert: (characters identityOfOpening: codePoint) isNotNil equals: fields third = 'o'.
			self assert: (characters identityOfClosing: codePoint) isNotNil equals: fields third = 'c'.
			fields third = 'o' ifTrue: [
				self assert: (characters identityOfOpening: codePoint) equals: (characters identityOfClosing: other) ] ].
	self assert: ((0 to: 16r10FFFF) count: [ :each | characters isBracket: each ]) equals: 130
]

{ #category : 'tests' }
BidiDataTest >> testCodePointsBeyondUnicode [
	"Pharo can make such a character."

	self assert: (BidiCharacters current typeNameOf: 16r110000) equals: #L
]

{ #category : 'tests' }
BidiDataTest >> testGeneratedMethodsAreCurrent [
	"The bytes are compared before they are compressed: the gzip of another version of Pharo may write them in another way."

	| generator |
	generator := BidiDataGenerator on: BidiDataFiles directory.
	self assert: BidiData unpackedBytes equals: generator bytes.
	self assert: BidiData unicodeVersion equals: generator unicodeVersion
]

{ #category : 'tests' }
BidiDataTest >> testHiddenCharacters [

	| characters |
	characters := BidiCharacters current.
	#( 16rA 16rD 16rAD 16r61C 16r200B 16r200D 16r200E 16r200F 16r2028 16r2029 16r202A 16r202E 16r2066 16r2069 16rFE0F 16rFEFF ) do: [
		:each | self assert: each -> (characters isHidden: each) equals: each -> true ].
	#( 16r9 16r20 16r28 16r300 16r5B0 16r5D0 16r627 16r661 16r3000 16r1F600 ) do: [ :each |
		self assert: each -> (characters isHidden: each) equals: each -> false ]
]

{ #category : 'tests' }
BidiDataTest >> testMirroredFlagIsThatOfTheFile [

	| characters expected |
	characters := BidiCharacters current.
	expected := Set new.
	(self linesOf: 'extracted/DerivedBinaryProperties.txt') do: [ :fields |
		fields second = 'Bidi_Mirrored' ifTrue: [ expected addAll: (self codePointsOf: fields first) ] ].
	self denyEmpty: expected.
	self assert: ((0 to: 16r10FFFF) select: [ :each | characters isMirrored: each ]) asSet equals: expected
]

{ #category : 'tests' }
BidiDataTest >> testMirrorsAreThoseOfTheFile [

	| characters lines |
	characters := BidiCharacters current.
	lines := self linesOf: 'BidiMirroring.txt'.
	self assert: lines size equals: 438.
	lines do: [ :fields |
			| character |
			character := (self codePointsOf: fields first) first asCharacter.
			self assert: (characters mirrorOf: character) asInteger equals: (self codePointsOf: fields second) first.
			self assert: (characters isMirrored: character) ].
	self assert: ((0 to: 16r10FFFF) count: [ :each | (characters mirrorOf: each) isNotNil ]) equals: 438
]

{ #category : 'tests' }
BidiDataTest >> testTheTwoAngleBracketsAreTheSame [
	"BD16 says that U+2329 and U+232A pair with U+3008 and U+3009, which are canonically equivalent."

	| characters |
	characters := BidiCharacters current.
	self assert: (characters identityOfOpening: 16r2329) equals: (characters identityOfClosing: 16r3009).
	self assert: (characters identityOfOpening: 16r3008) equals: (characters identityOfClosing: 16r232A)
]

{ #category : 'tests' }
BidiDataTest >> testTypesAreThoseOfTheFile [
	"The file names all the characters that Unicode has assigned. The others have default types, such as R in the blocks of Hebrew."

	| characters named |
	characters := BidiCharacters current.
	named := 0.
	(self linesOf: 'extracted/DerivedBidiClass.txt') do: [ :fields |
			(self codePointsOf: fields first) do: [ :each |
					named := named + 1.
					self assert: each -> (characters typeNameOf: each) equals: each -> fields second asSymbol ] ].
	self assert: named > 280000.
	{
		(16r5FF -> #R).
		(16r7BF -> #AL).
		(16r20CF -> #ET).
		(16r10D3F -> #AL).
		(16r1EEFF -> #AL).
		(16rFFFFF -> #BN).
		(16r10FFFF -> #BN).
		(16r378 -> #L) } do: [ :each | self assert: each key -> (characters typeNameOf: each key) equals: each ]
]

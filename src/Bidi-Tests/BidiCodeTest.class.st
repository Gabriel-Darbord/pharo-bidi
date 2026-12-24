"
I test the package Bidi-Code: `BidiCode`, `BidiCodeScanner` and `BidiCodeRule`.
"
Class {
	#name : 'BidiCodeTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiCodeTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'running' }
BidiCodeTest >> descriptionsOf: aString [

	^ (BidiCode on: aString) problems collect: [ :each | each description ]
]

{ #category : 'running' }
BidiCodeTest >> hebrew [

	^ BidiSamples hebrewArticle first: 10
]

{ #category : 'running' }
BidiCodeTest >> mark: codePoint [

	^ codePoint asCharacter asString
]

{ #category : 'tests - scanner' }
BidiCodeTest >> testAtoms [

	| source |
	source := 'at: x "one' , String lf , 'two" ^ #(3.14 ''it''''s'' $'' $") a:=2.'.
	self
		assert: ((BidiCode on: source) atoms collect: [ :each | each kind -> (source copyFrom: each start to: each stop) ])
		equals: {
				(#word -> 'at:').
				(#word -> 'x').
				(#sign -> '"').
				(#comment -> 'one').
				(#comment -> 'two').
				(#sign -> '"').
				(#sign -> '^').
				(#sign -> '#').
				(#sign -> '(').
				(#word -> '3.14').
				(#sign -> '''').
				(#string -> 'it''''s').
				(#sign -> '''').
				(#sign -> '$''').
				(#sign -> '$"').
				(#sign -> ')').
				(#word -> 'a').
				(#sign -> ':').
				(#sign -> '=').
				(#word -> '2').
				(#sign -> '.') }
]

{ #category : 'tests - scanner' }
BidiCodeTest >> testAtomsOfUnfinishedCode [

	self assert: ((BidiCode on: 'a "b') atoms collect: [ :each | each kind ]) equals: #( word sign comment ).
	self assert: ((BidiCode on: 'a ''') atoms collect: [ :each | each kind ]) equals: #( word sign ).
	self assert: ((BidiCode on: '$') atoms collect: [ :each | each kind ]) equals: #( sign )
]

{ #category : 'tests' }
BidiCodeTest >> testClassComment [

	| code |
	code := BidiCode onCommentOf: self class.
	self assertEmpty: code problems.
	self assert: code origin equals: self class
]

{ #category : 'tests' }
BidiCodeTest >> testImageHasNoProblem [
	"No false alarm in the comments, the strings and the class comments of the image. Methods of this package write marks as code points."

	self assertEmpty: BidiCode problemsInSystem
]

{ #category : 'tests - marks' }
BidiCodeTest >> testInvisibleLetter [
	"Pharo takes four invisible characters for letters, those that fill a place in Korean script. So a variable can have a name that nobody sees. The code compiles, and the check finds it."

	#( 16r115F 16r1160 16r3164 16rFFA0 ) do: [ :codePoint |
			| source |
			source := '| {1} | {1} := 3. {1} + 1' format: { (self mark: codePoint) }.
			self
				assert: (OpalCompiler new
						 source: source;
						 evaluate)
				equals: 4.
			self assert: (BidiCode on: source) problems size equals: 3 ]
]

{ #category : 'tests - marks' }
BidiCodeTest >> testMarkAtTheEndOfALineOfAComment [
	"The effect of a mark ends with its line."

	self assertEmpty: (self descriptionsOf: 'foo "' , (self mark: 16r202E) , 'one' , String cr , 'two" ^ 1')
]

{ #category : 'tests - marks' }
BidiCodeTest >> testMarkInsideItsComment [
	"A mark that ends where it began is no problem."

	self assertEmpty: (self descriptionsOf: 'foo "' , (self mark: 16r202B) , self hebrew , (self mark: 16r202C) , '" ^ self').
	self assertEmpty: (self descriptionsOf: 'foo ^ ''' , (BidiText isolate: self hebrew) , ''' size')
]

{ #category : 'tests - marks' }
BidiCodeTest >> testMarkOutsideText [
	"Pharo does not compile this."

	self
		assert: (self descriptionsOf: 'foo ^ a' , (self mark: 16r200B) , 'b')
		equals: #( 'ZWSP stands outside comments and strings' ).
	self
		should: [
				OpalCompiler new
					source: '^ 3 ' , (self mark: 16r200E) , '+ 4';
					evaluate ]
		raise: Error
		whoseDescriptionIncludes: 'nknown character'
		description: 'The compiler takes a direction mark between two words.'
]

{ #category : 'tests - marks' }
BidiCodeTest >> testMarkThatLeavesItsComment [

	self
		assert: (self descriptionsOf: 'foo "' , (self mark: 16r202E) , '" ^ 1')
		equals: #( 'RLO changes the order of the text after its comment' )
]

{ #category : 'tests - marks' }
BidiCodeTest >> testMarkThatLeavesItsString [

	self
		assert: (self descriptionsOf: 'foo ^ ''user' , (self mark: 16r2067) , '''= name')
		equals: #( 'RLI changes the order of the text after its string' )
]

{ #category : 'tests - order' }
BidiCodeTest >> testOrderIsKeptByLetters [

	self assertEmpty: (self descriptionsOf: 'foo ^ self from: ''' , self hebrew , ''' to: ''' , self hebrew , '''')
]

{ #category : 'tests - order' }
BidiCodeTest >> testOrderIsKeptByLines [

	self assertEmpty: (self descriptionsOf: 'foo ^ #( ''' , self hebrew , '''' , String cr , '''' , self hebrew , ''' )')
]

{ #category : 'tests - order' }
BidiCodeTest >> testOrderOfArray [
	"Two strings with only signs between them are shown in the wrong order, without any mark. This is the example with the letters from alef to tav of UTS #55, section 1.2.3."

	self
		assert: (self descriptionsOf: 'foo ^ #( ''' , self hebrew , ''' ''' , self hebrew , ''' )')
		equals: #( 'the parts of the line are shown in another order' )
]

{ #category : 'tests - order' }
BidiCodeTest >> testOrderOfNumberAfterHebrew [
	"A number after a letter from right to left goes to its left, with the signs between them. The isolate prevents it."

	self
		assert: (self descriptionsOf: 'foo "' , self hebrew , '" ^ 1')
		equals: #( 'the parts of the line are shown in another order' ).
	self assertEmpty: (self descriptionsOf: 'foo "' , (BidiText isolate: self hebrew) , '" ^ 1')
]

{ #category : 'tests' }
BidiCodeTest >> testRule [

	| method critiques |
	method := OpalCompiler new
		          source: 'foo "' , (self mark: 16r202E) , '" ^ 1';
		          class: self class;
		          compile.
	method propertyAt: #source put: 'foo "' , (self mark: 16r202E) , '" ^ 1'.
	critiques := OrderedCollection new.
	BidiCodeRule new check: method forCritiquesDo: [ :each | critiques add: each ].
	self assert: critiques size equals: 1.
	self assert: (critiques first title includesSubstring: 'RLO').
	self assert: BidiCodeRule checksMethod
]

{ #category : 'tests - scanner' }
BidiCodeTest >> testSameCommentsAsTheParser [
	"Compare the scanner with the parser of Pharo, on real methods. The atoms leave out the ends of the lines."

	OrderedCollection methods , String methods , Date methods do: [ :method |
			| source here there |
			source := method sourceCode.
			here := String streamContents: [ :stream |
					        (BidiCode onMethod: method) atoms
						        select: [ :atom | atom kind = #comment ]
						        thenDo: [ :atom | stream nextPutAll: (source copyFrom: atom start to: atom stop) ] ].
			there := String streamContents: [ :stream |
					         ((method ast allComments collect: [ :each | each sourceInterval ]) sorted: [ :a :b | a first <= b first ]) do: [
						         :comment | stream nextPutAll: (source copyFrom: comment first + 1 to: comment last - 1) ] ].
			self assert: (here reject: [ :each | each isSeparator ]) equals: (there reject: [ :each | each isSeparator ]) ]
]

{ #category : 'tests - marks' }
BidiCodeTest >> testSoftHyphen [
	"This is the only invisible character that fits in one byte, so the string can be a ByteString."

	| hyphen |
	hyphen := self mark: 16rAD.
	self assert: (self descriptionsOf: 'foo' , hyphen , 'bar ^ 1') equals: #( 'SHY stands outside comments and strings' ).
	self assertEmpty: (self descriptionsOf: 'foo "' , hyphen , '" ^ ''' , hyphen , '''').
	self assert: ((0 to: 255) select: [ :each | (BidiMarkFinder on: each asCharacter asString) hasMarks ]) asArray equals: #( 16rAD )
]

{ #category : 'tests - marks' }
BidiCodeTest >> testTrojanMethod [
	"The attack 'early return' as a method: the return looks like a part of the comment."

	| code |
	code := BidiCode on: 'withdraw: amount' , String cr , String tab , '"Take the money away.' , (self mark: 16r2067) , '" ^ self'.
	self assert: code problems size equals: 1.
	self assert: code problems first visibleLine equals: String tab , '"Take the money away.«RLI»" ^ self'
]

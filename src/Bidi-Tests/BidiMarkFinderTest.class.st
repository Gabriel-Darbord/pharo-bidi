"
I test `BidiMarkFinder` and `BidiMark`, also with the examples of ""Trojan Source"" in `data/trojan-source`.
"
Class {
	#name : 'BidiMarkFinderTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'running' }
BidiMarkFinderTest >> examplesNamed: aName do: aBlock [
	"The names are written in different ways: commenting-out.py, CommentingOut.java. Give the block the finder and the path of each example, and check that there is one in most languages."

	| files |
	files := BidiDataFiles trojanSourceDirectory allFiles select: [ :each |
		         (each basenameWithoutExtension asLowercase copyWithout: $-) = aName ].
	self assert: files size >= 4.
	files do: [ :each | aBlock value: (BidiMarkFinder on: each contents) value: each pathString ]
]

{ #category : 'running' }
BidiMarkFinderTest >> mark: codePoint [

	^ codePoint asCharacter asString
]

{ #category : 'tests' }
BidiMarkFinderTest >> testIsolateEndsItsEmbeddings [

	| finder |
	finder := BidiMarkFinder on: (self mark: 16r2066) , (self mark: 16r202E) , 'a' , (self mark: 16r2069) , 'b'.
	self assertEmpty: finder unterminatedMarks.
	self assert: (finder marks collect: [ :each | each closingIndex ]) equals: #( 4 4 nil )
]

{ #category : 'tests' }
BidiMarkFinderTest >> testLineEndEndsNothing [
	"A mark without an end is told, also when another line has one."

	| finder |
	finder := BidiMarkFinder on: (self mark: 16r202E) , 'a' , String lf , (self mark: 16r202C).
	self assert: (finder unterminatedMarks collect: [ :each | each index ]) equals: #( 1 )
]

{ #category : 'tests' }
BidiMarkFinderTest >> testNames [

	| string |
	string := (#( 16r200E 16r200F 16r061C 16r200B 16r200C 16r200D 16rFEFF 16rFE0F 16r3164 16r2067 ) collect: [ :each |
		           each asCharacter ]) as: String.
	self
		assert: ((BidiMarkFinder on: string) marks collect: [ :each | each name ])
		equals: #( 'LRM' 'RLM' 'ALM' 'ZWSP' 'ZWNJ' 'ZWJ' 'ZWNBSP' 'VS16' 'U+3164' 'RLI' )
]

{ #category : 'tests' }
BidiMarkFinderTest >> testOverlongEndEndsOnlyEmbeddings [
	"A PDF ends no isolate, and a PDI without an isolate ends nothing."

	| finder |
	finder := BidiMarkFinder on: (self mark: 16r2067) , (self mark: 16r202C) , 'a'.
	self assert: finder unterminatedMarks size equals: 1.
	finder := BidiMarkFinder on: (self mark: 16r202B) , (self mark: 16r2069) , 'a'.
	self assert: finder unterminatedMarks size equals: 1
]

{ #category : 'tests' }
BidiMarkFinderTest >> testPart [

	| string |
	string := 'ab' , (self mark: 16r200F) , 'cd' , (self mark: 16r200F).
	self assert: (BidiMarkFinder on: string from: 2 to: 4) visibleString equals: 'b«RLM»c'
]

{ #category : 'tests' }
BidiMarkFinderTest >> testPlainTextHasNoMark [

	self deny: (BidiMarkFinder on: 'one' , String crlf , String tab , 'two' , (self mark: 16r2028) , (self mark: 0)) hasMarks
]

{ #category : 'tests' }
BidiMarkFinderTest >> testTrojanSourceInvisibleNames [

	self examplesNamed: 'invisiblefunction' do: [ :finder :path |
			self assert: finder marks size = 2 description: path.
			self assertEmpty: finder directionMarks ]
]

{ #category : 'tests' }
BidiMarkFinderTest >> testTrojanSourceLookalikesAreNotFound [
	"These examples have a Cyrillic letter in the place of a Latin one. This package does not look for them. When it does one day, this test says that the documentation must change."

	self examplesNamed: 'homoglyphfunction' do: [ :finder :path | self deny: finder hasMarks description: path ]
]

{ #category : 'tests' }
BidiMarkFinderTest >> testTrojanSourceReordering [
	"All examples that hide code behind direction marks have an explicit mark without an end."

	#( 'commentingout' 'earlyreturn' 'stretchedstring' ) do: [ :name |
		self examplesNamed: name do: [ :finder :path | self assert: finder unterminatedMarks isNotEmpty description: path ] ]
]

{ #category : 'tests' }
BidiMarkFinderTest >> testVisibleString [

	self assert: (BidiMarkFinder on: 'if' , (self mark: 16r202E) , (self mark: 16r200B) , 'x') visibleString equals: 'if«RLO»«ZWSP»x'
]

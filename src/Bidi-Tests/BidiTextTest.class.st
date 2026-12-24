Class {
	#name : 'BidiTextTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiTextTest >> marked: aString [
	"Write FIRST STRONG ISOLATE as ?, and the other marks as BidiNotation does."

	^ BidiNotation encode: (aString copyReplaceAll: (String with: 16r2068 asCharacter) with: '?')
]

{ #category : 'tests' }
BidiTextTest >> testEachParagraphHasItsDirection [

	| string |
	string := BidiNotation decode: 'abc' , String lf , 'ABC' , String lf , '12'.
	self assert: ((BidiText on: string) paragraphs collect: [ :each | each level ]) equals: #( 0 1 0 ).
	self assert: ((BidiText on: string level: 1) paragraphs collect: [ :each | each level ]) equals: #( 1 1 1 )
]

{ #category : 'tests' }
BidiTextTest >> testEndOfTheTextIsNotAnotherParagraph [

	self assert: (BidiText on: 'a' , String lf) paragraphs size equals: 1.
	self assert: (BidiText on: '') paragraphs size equals: 1
]

{ #category : 'tests' }
BidiTextTest >> testIsolate [

	self assert: (self marked: (BidiText isolate: 'ab')) equals: '?ab}'.
	self assert: (self marked: (BidiText isolate: '')) equals: '?}'.
	self assert: (self marked: (BidiText isolateLeftToRight: 'ab')) equals: '<ab}'.
	self assert: (self marked: (BidiText isolateRightToLeft: 'ab')) equals: '{ab}'
]

{ #category : 'tests' }
BidiTextTest >> testIsolateKeepsTheOrderOfTheMessage [
	"Without the isolate, the number after the name becomes a part of the name."

	| name message |
	name := BidiNotation decode: 'ABC'.
	message := [ :shown | BidiNotation encode: (BidiParagraph on: 'user ' , shown , ': 3 files') line visualString ].
	self assert: (message value: name) equals: 'user 3 :CBA files'.
	self assert: (message value: (BidiText isolate: name)) equals: 'user CBA: 3 files'
]

{ #category : 'tests' }
BidiTextTest >> testIsolateOfAStringWithMarks [
	"The marks in the string cannot reach the text around it."

	self assert: (self marked: (BidiText isolate: (BidiNotation decode: 'a}b'))) equals: '?ab}'.
	self assert: (self marked: (BidiText isolate: (BidiNotation decode: 'a{b'))) equals: '?a{b}}'.
	self assert: (self marked: (BidiText isolate: (BidiNotation decode: 'a{b}}c'))) equals: '?a{b}c}'.
	self assert: (self marked: (BidiText isolate: 'a' , String lf , 'b')) equals: '?a}' , String lf , '?b}'
]

{ #category : 'tests' }
BidiTextTest >> testLineSeparatorEndsNoParagraph [
	"U+2028 cuts a line, not a paragraph. Unicode gives it the type of a space."

	self assert: (BidiText on: 'a' , (String with: 16r2028 asCharacter) , 'b') paragraphs size equals: 1
]

{ #category : 'tests' }
BidiTextTest >> testMarksEndWithTheParagraph [
	"Rule X8."

	| text |
	text := BidiText on: (BidiNotation decode: 'a{b' , String lf , 'c').
	self assert: (text paragraphs collect: [ :each | each levels asArray ]) equals: #( #( 0 0 2 0 ) #( 0 ) )
]

{ #category : 'tests' }
BidiTextTest >> testParagraphs [
	"Rule P1."

	| string |
	string := 'a' , String cr , 'b' , String crlf , 'c' , String lf , String lf , 'd' , (String with: 16r2029 asCharacter) , 'e'.
	self
		assert: ((BidiText on: string) paragraphs collect: [ :each |
					 {
						 each start.
						 each stop } ])
		equals: #( #( 1 2 ) #( 3 5 ) #( 6 7 ) #( 8 8 ) #( 9 10 ) #( 11 11 ) )
]

{ #category : 'tests' }
BidiTextTest >> testVisualString [

	| string |
	string := BidiNotation decode: 'one AB' , String crlf , 'CD 1' , String lf.
	self assert: (BidiNotation encode: (BidiText on: string) visualString) equals: 'one BA' , String crlf , '1 DC' , String lf
]

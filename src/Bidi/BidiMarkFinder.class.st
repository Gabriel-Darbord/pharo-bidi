"
I find the invisible characters of a string, and above all the direction marks. With them, a text can look different from what it is: see https://trojansource.codes and https://www.unicode.org/reports/tr55/.

```smalltalk
| finder |
finder := BidiMarkFinder on: 'user ' , 16r202E asCharacter asString , 'nimda'.
finder unterminatedMarks size. ""1""
finder visibleString. ""'user «RLO»nimda'""
```

A direction mark is no fault: Arabic and Hebrew texts need them. An explicit mark that has no end is a reason to look, because it changes the order of all that comes after it on the line: ask `unterminatedMarks`. Every example of ""Trojan Source"" that uses direction marks has one.

To check Pharo code, use `BidiCode` in the package Bidi-Code. It knows what a comment and a string are, so it can say more.

I do not look for letters that look like other letters, such as the Cyrillic and the Latin ""a"".
"
Class {
	#name : 'BidiMarkFinder',
	#superclass : 'Object',
	#instVars : [
		'string',
		'start',
		'stop',
		'marks',
		'open',
		'openIsolates'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Safety',
	#package : 'Bidi',
	#tag : 'Safety'
}

{ #category : 'instance creation' }
BidiMarkFinder class >> on: aString [

	^ self on: aString from: 1 to: aString size
]

{ #category : 'instance creation' }
BidiMarkFinder class >> on: aString from: start to: stop [
	"Look only at a part of the string, as if there was nothing before and after it. The places are those of the whole string."

	^ self new setString: aString from: start to: stop
]

{ #category : 'private' }
BidiMarkFinder >> closeEmbeddingAt: index [

	(open isEmpty or: [ open last isIsolateInitiator ]) ifFalse: [ open removeLast closingIndex: index ]
]

{ #category : 'private' }
BidiMarkFinder >> closeIsolateAt: index [

	openIsolates = 0 ifTrue: [ ^ self ].
	openIsolates := openIsolates - 1.
	[
		open last closingIndex: index.
		open removeLast isIsolateInitiator ] whileFalse
]

{ #category : 'accessing' }
BidiMarkFinder >> directionMarks [

	^ self marks select: [ :each | each isDirectional ]
]

{ #category : 'accessing' }
BidiMarkFinder >> explicitMarks [

	^ self marks select: [ :each | each isExplicit ]
]

{ #category : 'private' }
BidiMarkFinder >> findMarks [
	"The definitions BD9 and BD11 say which PDI ends which isolate, and which PDF ends which embedding. A PDI also ends the embeddings inside its isolate, and the end of a paragraph ends everything."

	| characters found |
	characters := BidiCharacters current.
	found := OrderedCollection new.
	self forgetOpenMarks.
	start to: stop do: [ :index |
			| character |
			character := string at: index.
			(characters isHidden: character) ifTrue: [
					| type |
					type := characters typeOf: character asInteger.
					type = B ifTrue: [ self forgetOpenMarks ].
					(self isInvisible: character asInteger) ifTrue: [
						self follow: (found addLast: (BidiMark index: index codePoint: character asInteger type: type)) ] ] ].
	^ found asArray
]

{ #category : 'private' }
BidiMarkFinder >> follow: aMark [
	"Keep a mark that needs an end, and give a mark that is an end to those that wait for it."

	aMark isInitiator ifTrue: [ open addLast: aMark ].
	aMark isIsolateInitiator ifTrue: [ openIsolates := openIsolates + 1 ].
	aMark type = PDI ifTrue: [ self closeIsolateAt: aMark index ].
	aMark type = PDF ifTrue: [ self closeEmbeddingAt: aMark index ]
]

{ #category : 'private' }
BidiMarkFinder >> forgetOpenMarks [

	open := OrderedCollection new.
	openIsolates := 0
]

{ #category : 'testing' }
BidiMarkFinder >> hasMarks [

	^ self marks isNotEmpty
]

{ #category : 'private' }
BidiMarkFinder >> isInvisible: codePoint [
	"Not the control characters, and not the two separators that end a line or a paragraph."

	^ codePoint > 16r9F and: [ codePoint ~= 16r2028 and: [ codePoint ~= 16r2029 ] ]
]

{ #category : 'accessing' }
BidiMarkFinder >> marks [
	"Answer all invisible characters, in the order of the string. Spaces, tabs, line ends and the old control characters do not count."

	^ marks ifNil: [ marks := self findMarks ]
]

{ #category : 'printing' }
BidiMarkFinder >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: self marks size;
		nextPutAll: ' marks)'
]

{ #category : 'initialization' }
BidiMarkFinder >> setString: aString from: first to: last [

	string := aString.
	start := first.
	stop := last
]

{ #category : 'accessing' }
BidiMarkFinder >> unterminatedMarks [
	"Answer the marks that change the order of all the text after them, up to the end of the line."

	^ self marks reject: [ :each | each isTerminated ]
]

{ #category : 'converting' }
BidiMarkFinder >> visibleString [
	"Answer the text with the name of each invisible character in its place. The marks have no effect any more: this is for a program that shows the characters one after the other, such as a tool of Pharo."

	| next |
	next := start.
	^ String new: stop - start + 1 streamContents: [ :stream |
			  self marks do: [ :mark |
					  stream
						  nextPutAll: (string copyFrom: next to: mark index - 1);
						  nextPutAll: '«';
						  nextPutAll: mark name;
						  nextPutAll: '»'.
					  next := mark index + 1 ].
			  stream nextPutAll: (string copyFrom: next to: stop) ]
]

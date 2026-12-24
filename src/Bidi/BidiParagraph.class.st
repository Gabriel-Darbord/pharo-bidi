"
I am one paragraph of a string, with the level of each of its characters. An even level is from left to right, an odd one from right to left.

```smalltalk
| paragraph |
paragraph := BidiParagraph on: 'one (two) three'.
paragraph level. ""0""
(paragraph lineFrom: 5 to: 9) runs size. ""1""
```

`on:` finds the direction of the paragraph from its first letter, rules P2 and P3 of UAX #9. When the program knows the direction, use `leftToRightOn:` or `rightToLeftOn:`.

I may be a part of a longer string, and all places that I take and answer are places in that string, from 1. I never change the string. Do not change it either while you use me: I read it again when I need it.

The order in which characters are shown belongs to a line, not to a paragraph: cut me with `lineFrom:to:` and ask the `BidiLine`. `line` is the whole paragraph on one line.

A paragraph that has only characters from left to right is found out quickly, `isPlain`, and gets no list of levels before somebody asks for it.
"
Class {
	#name : 'BidiParagraph',
	#superclass : 'Object',
	#instVars : [
		'string',
		'start',
		'stop',
		'level',
		'isPlain',
		'types',
		'levels',
		'caretStops'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Layout',
	#package : 'Bidi',
	#tag : 'Layout'
}

{ #category : 'instance creation' }
BidiParagraph class >> leftToRightOn: aString [

	^ self on: aString level: 0
]

{ #category : 'instance creation' }
BidiParagraph class >> on: aString [
	"The first letter tells the direction of the paragraph. A paragraph without any letter is from left to right."

	^ self on: aString level: nil
]

{ #category : 'instance creation' }
BidiParagraph class >> on: aString defaultLevel: aLevel [
	"The first letter tells the direction of the paragraph. A paragraph without any letter takes the level given."

	| paragraph |
	paragraph := self on: aString level: nil.
	^ paragraph hasStrongCharacter
		  ifTrue: [ paragraph ]
		  ifFalse: [ self on: aString level: aLevel ]
]

{ #category : 'instance creation' }
BidiParagraph class >> on: aString from: start to: stop level: aLevelOrNil [
	"Take a part of the string that is known to be one paragraph."

	(aLevelOrNil isNil or: [ aLevelOrNil between: 0 and: 1 ]) ifFalse: [ self error: 'The level of a paragraph is 0 or 1.' ].
	^ self new
		  setString: aString
		  from: start
		  to: stop
		  level: aLevelOrNil
]

{ #category : 'instance creation' }
BidiParagraph class >> on: aString level: aLevelOrNil [
	"The level is 0 for a paragraph from left to right, 1 for one from right to left, and nil when the first letter tells."

	| end |
	end := BidiText endOfParagraphIn: aString from: 1.
	end = aString size ifFalse: [
		self error: 'The string has more than one paragraph. Use BidiText on: to get a BidiParagraph for each.' ].
	^ self
		  on: aString
		  from: 1
		  to: end
		  level: aLevelOrNil
]

{ #category : 'instance creation' }
BidiParagraph class >> rightToLeftOn: aString [

	^ self on: aString level: 1
]

{ #category : 'caret' }
BidiParagraph >> caretStops: aBlock [
	"The block takes a place in the string and answers whether a caret may stand before the character there. Give one that knows the grapheme clusters, for texts with emoji for instance."

	caretStops := aBlock
]

{ #category : 'accessing' }
BidiParagraph >> endOfText [
	"Answer the place of the last character before the end of the paragraph, such as a line feed."

	| place characters |
	characters := BidiCharacters current.
	place := stop.
	[ place >= start and: [ characters isParagraphSeparator: (string at: place) ] ] whileTrue: [ place := place - 1 ].
	^ place
]

{ #category : 'testing' }
BidiParagraph >> hasOnlyLeftToRight [
	"Answer whether no character can bring a level above 0. No such character has a code below 16r590, so most texts need no look at the table of types. A ByteString cannot hold one at all."

	| characters code |
	string isWideString ifFalse: [ ^ true ].
	characters := BidiCharacters current.
	start to: stop do: [ :index |
			code := string wordAt: index.
			(code >= 16r590 and: [ self mayRaiseLevel: (characters typeOf: code) ]) ifTrue: [ ^ false ] ].
	^ true
]

{ #category : 'testing' }
BidiParagraph >> hasStrongCharacter [
	"Answer whether rule P2 finds a letter."

	^ (self newResolver: BidiResolver level: nil) ruleP2 isNotNil
]

{ #category : 'testing' }
BidiParagraph >> includesPlace: index [

	^ index between: start and: stop
]

{ #category : 'caret' }
BidiParagraph >> isCaretStop: index [
	"Answer whether a caret may stand before this character. Without a block from `caretStops:`, it may stand everywhere but before a mark that sits on the character before it."

	(self includesPlace: index) ifFalse: [ ^ true ].
	caretStops ifNotNil: [ ^ caretStops value: index ].
	^ (self typeAt: index) ~= NSM
]

{ #category : 'testing' }
BidiParagraph >> isHidden: index [
	"Answer whether the character at this place is not drawn, such as a direction mark."

	^ BidiCharacters current isHidden: (string at: index)
]

{ #category : 'testing' }
BidiParagraph >> isPlain [
	"Answer whether each character is from left to right, so that the text can be drawn as it is."

	^ isPlain
]

{ #category : 'testing' }
BidiParagraph >> isRightToLeft [
	"Answer whether the paragraph itself is from right to left. It then begins at the right."

	^ level odd
]

{ #category : 'accessing' }
BidiParagraph >> level [
	"Answer 0 when the paragraph is from left to right, and 1 when it is from right to left."

	^ level
]

{ #category : 'accessing' }
BidiParagraph >> levelAt: index [

	^ isPlain
		  ifTrue: [ 0 ]
		  ifFalse: [ levels at: index - start + 1 ]
]

{ #category : 'accessing' }
BidiParagraph >> levels [
	"Answer the level of each character, before the text is cut into lines. The first is for the character at `start`. A line can have other levels at its end: ask the line for those."

	^ levels ifNil: [ levels := ByteArray new: self size ]
]

{ #category : 'lines' }
BidiParagraph >> line [
	"Answer the whole paragraph as one line."

	^ self lineFrom: start to: stop
]

{ #category : 'lines' }
BidiParagraph >> lineFrom: first to: last [
	"Answer the line that holds the characters from the place `first` to the place `last`."

	(first >= start and: [ last <= stop and: [ first <= (last + 1) ] ]) ifFalse: [
			self error: ('The line from {1} to {2} is not inside the paragraph.' format: {
						 first.
						 last }) ].
	^ BidiLine on: self from: first to: last
]

{ #category : 'lines' }
BidiParagraph >> linesEndingAt: aCollection [
	"Answer the lines when the paragraph is cut after each of these places, which are in order. The last line needs no place."

	| first |
	first := start.
	^ Array streamContents: [ :lines |
			  aCollection do: [ :each |
					  lines nextPut: (self lineFrom: first to: each).
					  first := each + 1 ].
			  (first <= stop or: [ first = start ]) ifTrue: [ lines nextPut: (self lineFrom: first to: stop) ] ]
]

{ #category : 'testing' }
BidiParagraph >> mayRaiseLevel: aType [

	^ aType = R or: [ aType = AL or: [ aType = AN or: [ aType >= LRI and: [ aType ~= PDI and: [ aType ~= PDF ] ] ] ] ]
]

{ #category : 'initialization' }
BidiParagraph >> newResolver: aClass level: aLevelOrNil [

	^ aClass
		  on: string
		  from: start
		  types: self types
		  level: aLevelOrNil
]

{ #category : 'printing' }
BidiParagraph >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' from ';
		print: start;
		nextPutAll: ' to ';
		print: stop;
		nextPutAll: ' level ';
		print: level
]

{ #category : 'initialization' }
BidiParagraph >> resolveWith: aResolver [

	aResolver resolve.
	level := aResolver paragraphLevel.
	levels := aResolver levels
]

{ #category : 'initialization' }
BidiParagraph >> setString: aString from: startIndex to: stopIndex level: aLevelOrNil [

	string := aString.
	start := startIndex.
	stop := stopIndex.
	isPlain := aLevelOrNil ~= 1 and: [ self hasOnlyLeftToRight ].
	isPlain
		ifTrue: [ level := 0 ]
		ifFalse: [ self resolveWith: (self newResolver: BidiResolver level: aLevelOrNil) ]
]

{ #category : 'accessing' }
BidiParagraph >> size [

	^ stop - start + 1
]

{ #category : 'accessing' }
BidiParagraph >> start [
	"Answer the place in the string of my first character."

	^ start
]

{ #category : 'accessing' }
BidiParagraph >> stop [
	"Answer the place in the string of my last character. It includes the end of the paragraph, such as a line feed."

	^ stop
]

{ #category : 'accessing' }
BidiParagraph >> string [
	"Answer the whole string, of which I may be only a part."

	^ string
]

{ #category : 'accessing' }
BidiParagraph >> typeAt: index [

	^ self types at: index - start + 1
]

{ #category : 'accessing' }
BidiParagraph >> types [
	"Answer the Bidi_Class of each character, as numbers of `BidiTypes`. The first is for the character at `start`."

	^ types ifNil: [ types := BidiCharacters current typesOf: string from: start to: stop ]
]

{ #category : 'lines' }
BidiParagraph >> visualIndexOf: index [
	"Answer the visual index when the whole paragraph is on one line. For more than one question, keep the line and ask it."

	^ self line visualIndexOf: index
]

{ #category : 'writing' }
BidiParagraph >> writeOn: aStream isolatedWith: aCharacter [
	"Write the text between this mark and its end, as `BidiText class>>isolate:` explains."

	| end popMark open |
	end := self endOfText.
	popMark := 16r2069 asCharacter.
	open := 0.
	aStream nextPut: aCharacter.
	start to: end do: [ :index |
			| type |
			type := self typeAt: index.
			(type between: LRI and: FSI) ifTrue: [ open := open + 1 ].
			type = PDI ifTrue: [ open := open - 1 ].
			open < 0
				ifTrue: [ open := 0 ]
				ifFalse: [ aStream nextPut: (string at: index) ] ].
	open + 1 timesRepeat: [ aStream nextPut: popMark ].
	end + 1 to: stop do: [ :index | aStream nextPut: (string at: index) ]
]

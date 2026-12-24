"
I am a text with any number of paragraphs. I cut the string into paragraphs, rule P1 of UAX #9, and answer a `BidiParagraph` for each. All places are those of the whole string.

```smalltalk
| text |
text := BidiText on: 'one', String crlf, 'two'.
text paragraphs size. ""2""
text paragraphs last start. ""6""
```

A carriage return with a line feed after it is one end. The end of a paragraph is a part of the paragraph.

My class side also prepares a string that is put inside another one: see `isolate:`.
"
Class {
	#name : 'BidiText',
	#superclass : 'Object',
	#instVars : [
		'string',
		'requestedLevel',
		'paragraphs'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Layout',
	#package : 'Bidi',
	#tag : 'Layout'
}

{ #category : 'rules' }
BidiText class >> endOfParagraphIn: aString from: start [
	"Rule P1: answer the place of the last character of the paragraph that begins at `start`. The character that ends a paragraph is a part of it, and a line feed after a carriage return too."

	| characters |
	characters := BidiCharacters current.
	start to: aString size do: [ :index |
			| character |
			character := aString at: index.
			(characters isParagraphSeparator: character) ifTrue: [
					^ (character = Character cr and: [ index < aString size and: [ (aString at: index + 1) = Character lf ] ])
						  ifTrue: [ index + 1 ]
						  ifFalse: [ index ] ] ].
	^ aString size
]

{ #category : 'preparing strings' }
BidiText class >> isolate: aString [
	"Answer the string between two marks, so that it does not change the order of the text it is put into, nor that text its order. The first mark is FIRST STRONG ISOLATE: the first letter of the string tells its direction. Use this for a name or a title that a user wrote, in a message or a report.
	The marks have an effect only when the program that shows the text knows them, as a browser does. To show the text in a program that does not, use `visualString` on the whole text."

	^ self isolate: aString with: 16r2068 asCharacter
]

{ #category : 'preparing strings' }
BidiText class >> isolate: aString with: aCharacter [
	"An isolate ends at the end of its paragraph, so each paragraph of the string gets its marks. A POP DIRECTIONAL ISOLATE that ends nothing in the string would end the new isolate too early: it is left out. An isolate that is still open at the end is ended."

	^ String
		  new: aString size + 2
		  streamContents: [ :stream |
		  (self on: aString level: 0) paragraphs do: [ :paragraph | paragraph writeOn: stream isolatedWith: aCharacter ] ]
]

{ #category : 'preparing strings' }
BidiText class >> isolateLeftToRight: aString [
	"The same as `isolate:`, for a string that is always from left to right, such as a path or a piece of code."

	^ self isolate: aString with: 16r2066 asCharacter
]

{ #category : 'preparing strings' }
BidiText class >> isolateRightToLeft: aString [

	^ self isolate: aString with: 16r2067 asCharacter
]

{ #category : 'instance creation' }
BidiText class >> on: aString [
	"The first letter of each paragraph tells the direction of that paragraph."

	^ self on: aString level: nil
]

{ #category : 'instance creation' }
BidiText class >> on: aString level: aLevelOrNil [
	"All paragraphs take the level: 0 from left to right, 1 from right to left, nil when the first letter of each one tells."

	^ self new setString: aString level: aLevelOrNil
]

{ #category : 'accessing' }
BidiText >> paragraphAt: index [
	"Answer the paragraph with the character at this place in the string. The place after the last character belongs to the last paragraph."

	index = (string size + 1) ifTrue: [ ^ self paragraphs last ].
	^ self paragraphs findBinary: [ :paragraph |
			  index < paragraph start
				  ifTrue: [ -1 ]
				  ifFalse: [
						  index > paragraph stop
							  ifTrue: [ 1 ]
							  ifFalse: [ 0 ] ] ]
]

{ #category : 'accessing' }
BidiText >> paragraphs [
	"Answer the paragraphs in the order of the string. An empty string has one empty paragraph."

	^ paragraphs ifNil: [ paragraphs := self ruleP1 ]
]

{ #category : 'accessing' }
BidiText >> paragraphsForEditor [
	"Answer the paragraphs, and one more that is empty when a line feed ends the string. For rule P1 the line feed is the end of the last paragraph and nothing comes after it, but an editor shows a new line there, for the caret."

	| last |
	last := self paragraphs last.
	last endOfText = last stop ifTrue: [ ^ self paragraphs ].
	^ self paragraphs copyWith: (BidiParagraph
			   on: string
			   from: string size + 1
			   to: string size
			   level: requestedLevel)
]

{ #category : 'printing' }
BidiText >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	string printOn: aStream.
	aStream nextPut: $)
]

{ #category : 'rules' }
BidiText >> ruleP1 [
	"Cut the text into paragraphs."

	| start stop |
	start := 1.
	^ Array streamContents: [ :stream |
			  [
				  stop := self class endOfParagraphIn: string from: start.
				  stream nextPut: (BidiParagraph
						   on: string
						   from: start
						   to: stop
						   level: requestedLevel).
				  start := stop + 1.
				  start <= string size ] whileTrue ]
]

{ #category : 'initialization' }
BidiText >> setString: aString level: aLevelOrNil [

	string := aString.
	requestedLevel := aLevelOrNil
]

{ #category : 'accessing' }
BidiText >> string [

	^ string
]

{ #category : 'drawing' }
BidiText >> visualString [
	"Answer the text for a program that writes one character after the other from left to right and knows nothing of directions. Each paragraph is one line, and its end is kept."

	^ String new: string size streamContents: [ :stream |
			  self paragraphs do: [ :paragraph |
					  stream
						  nextPutAll: paragraph line visualString;
						  nextPutAll: (string copyFrom: paragraph endOfText + 1 to: paragraph stop) ] ]
]

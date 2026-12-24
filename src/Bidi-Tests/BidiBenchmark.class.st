"
I measure how long the library needs for a paragraph of a million characters and for a screen of text, beside the time that Pharo needs to draw the same text.

I answer a table in Markdown. It takes about a minute:

```smalltalk
BidiBenchmark new run
```

Each time is the shortest of three.
"
Class {
	#name : 'BidiBenchmark',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Bidi-Tests-Support',
	#package : 'Bidi-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
BidiBenchmark >> millisecondsFor: aBlock [
	"A short block runs often enough to be measured: the clock counts in milliseconds."

	| times |
	Smalltalk garbageCollect.
	times := aBlock timeToRun < 50 milliSeconds
		         ifTrue: [ 50 ]
		         ifFalse: [ 1 ].
	^ (1 to: 3)
		  inject: SmallInteger maxVal
		  into: [ :least :each | least min: [ times timesRepeat: aBlock ] timeToRun asMicroseconds / 1000.0 / times ]
]

{ #category : 'private' }
BidiBenchmark >> millisecondsToDraw: lines [
	"Pharo draws the lines on a form, 50 on each screen."

	| canvas font |
	canvas := (Form extent: 1000 @ 900 depth: 32) getCanvas.
	font := BidiMorph defaultFont.
	^ self millisecondsFor: [
			  lines withIndexDo: [ :each :index |
					  canvas
						  drawString: each
						  at: 0 @ (index \\ 50 * 18)
						  font: font
						  color: Color black ] ]
]

{ #category : 'texts' }
BidiBenchmark >> paragraphs [

	| letter |
	letter := BidiSamples hebrewArticle first: 1.
	^ {
		  ('A million characters, English' -> (self repeat: 'The quick brown fox jumps over the lazy dog. ' to: 1000000)).
		  ('A million characters, Hebrew' -> (self repeat: BidiSamples hebrewArticle , ' ' to: 1000000)).
		  ('A million characters, both and numbers' -> (self repeat: BidiSamples hebrewWithEnglish , ' 12, ' to: 1000000)).
		  ('A million characters, isolates 125 deep'
		   ->
		   (self
			    repeat: (String new: 124 withAll: 16r2067 asCharacter) , 'a(' , (String new: 124 withAll: 16r2069 asCharacter)
			    to: 1000000)).
		  ('A million characters, brackets in brackets'
		   -> (self repeat: (String new: 60 withAll: $() , letter , (String new: 60 withAll: $)) to: 1000000)) }
]

{ #category : 'private' }
BidiBenchmark >> repeat: aString to: size [

	^ (String streamContents: [ :aStream | [ aStream position < size ] whileTrue: [ aStream nextPutAll: aString ] ]) first: size
]

{ #category : 'private' }
BidiBenchmark >> report: aName levels: levels order: order drawing: drawing [

	stream
		nextPutAll: '| ';
		nextPutAll: aName.
	{
		levels.
		order.
		drawing } do: [ :each |
			stream nextPutAll: ' | '.
			stream nextPutAll: (each printShowingDecimalPlaces: (each > 10
						  ifTrue: [ 0 ]
						  ifFalse: [ 1 ])) ].
	stream
		nextPutAll: ' |';
		lf
]

{ #category : 'private' }
BidiBenchmark >> reportParagraph: anAssociation [

	| string lines |
	string := anAssociation value.
	lines := (1 to: string size by: 100) collect: [ :first | string copyFrom: first to: (first + 99 min: string size) ].
	self
		report: anAssociation key
		levels: (self millisecondsFor: [ (BidiParagraph on: string) levels ])
		order: (self millisecondsFor: [ (BidiParagraph on: string) line visualString ])
		drawing: (self millisecondsToDraw: lines)
]

{ #category : 'private' }
BidiBenchmark >> reportScreen: anAssociation [

	| lines |
	lines := anAssociation value.
	self
		report: anAssociation key
		levels: (self millisecondsFor: [ lines do: [ :each | (BidiParagraph on: each) levels ] ])
		order: (self millisecondsFor: [ lines do: [ :each | (BidiParagraph on: each) line visualString ] ])
		drawing: (self millisecondsToDraw: lines)
]

{ #category : 'running' }
BidiBenchmark >> run [

	^ String streamContents: [ :aStream |
			  stream := aStream.
			  stream
				  nextPutAll: '| Text | Levels (ms) | Order on a line, as a string (ms) | Pharo draws it (ms) |';
				  lf;
				  nextPutAll: '| --- | ---: | ---: | ---: |';
				  lf.
			  self paragraphs do: [ :each | self reportParagraph: each ].
			  self screens do: [ :each | self reportScreen: each ] ]
]

{ #category : 'texts' }
BidiBenchmark >> screens [
	"50 lines of 100 characters."

	^ {
		  ('A screen, English' -> ((1 to: 50) collect: [ :each | self repeat: 'The quick brown fox jumps over the lazy dog. ' to: 100 ])).
		  ('A screen, Arabic, Hebrew and English'
		   -> ((1 to: 50) collect: [ :each | self repeat: (BidiSamples all atWrap: each) value , ' ' to: 100 ])) }
]

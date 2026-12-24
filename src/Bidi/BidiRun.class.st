"
I am a part of a line whose characters all have the same level, so the same direction. A `BidiLine` makes me.

```smalltalk
| run |
run := (BidiParagraph on: 'one two') line runs first.
run string. ""'one two'""
run isRightToLeft. ""false""
```

`start` and `stop` are places in the string, `visualStart` and `visualStop` are places on the line. In a run from right to left, the character at `start` is the one at `visualStop`.

A shaping engine, such as HarfBuzz, wants `string` and the direction: it turns the characters around and mirrors them itself. A program that only draws one character after the other wants `visualString`.
"
Class {
	#name : 'BidiRun',
	#superclass : 'Object',
	#instVars : [
		'paragraph',
		'start',
		'stop',
		'level',
		'visualStart'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Layout',
	#package : 'Bidi',
	#tag : 'Layout'
}

{ #category : 'instance creation' }
BidiRun class >> in: aParagraph from: start to: stop level: aLevel [

	^ self new
		  setParagraph: aParagraph
		  from: start
		  to: stop
		  level: aLevel
]

{ #category : 'testing' }
BidiRun >> isMarkOrHidden: index [

	^ (paragraph typeAt: index) = NSM or: [ paragraph isHidden: index ]
]

{ #category : 'testing' }
BidiRun >> isRightToLeft [

	^ level odd
]

{ #category : 'accessing' }
BidiRun >> level [

	^ level
]

{ #category : 'printing' }
BidiRun >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' from ';
		print: start;
		nextPutAll: ' to ';
		print: stop;
		nextPutAll: ' level ';
		print: level
]

{ #category : 'drawing' }
BidiRun >> rightToLeftCharactersDo: aBlock [
	"From right to left the order is turned around. Rule L3 keeps the marks of a character after it, in their own order, because a program that draws one character after the other puts a mark on the character before it."

	| base last |
	last := stop.
	[ last >= start ] whileTrue: [
			base := last.
			[ base > start and: [ self isMarkOrHidden: base ] ] whileTrue: [ base := base - 1 ].
			base to: last do: [ :index | (paragraph isHidden: index) ifFalse: [ aBlock value: (self ruleL4: index) value: index ] ].
			last := base - 1 ]
]

{ #category : 'drawing' }
BidiRun >> ruleL4: index [
	"Answer the character to draw for the one at this place. From right to left, a character such as a bracket is drawn as its mirrored one, when Unicode has one. For the others only a font can do it: see `BidiCharacters>>isMirrored:`."

	| character |
	character := paragraph string at: index.
	self isRightToLeft ifFalse: [ ^ character ].
	^ (BidiCharacters current mirrorOf: character) ifNil: [ character ]
]

{ #category : 'initialization' }
BidiRun >> setParagraph: aParagraph from: startIndex to: stopIndex level: aLevel [

	paragraph := aParagraph.
	start := startIndex.
	stop := stopIndex.
	level := aLevel
]

{ #category : 'accessing' }
BidiRun >> size [

	^ stop - start + 1
]

{ #category : 'accessing' }
BidiRun >> start [
	"Answer the place in the string of my first character in the order of the string."

	^ start
]

{ #category : 'accessing' }
BidiRun >> stop [

	^ stop
]

{ #category : 'drawing' }
BidiRun >> string [
	"Answer my characters in the order of the string, not mirrored. A shaping engine wants them so."

	^ paragraph string copyFrom: start to: stop
]

{ #category : 'places' }
BidiRun >> stringIndexAt: visualIndex [
	"Answer the place in the string of the character at this place on the line."

	^ self isRightToLeft
		  ifTrue: [ stop - visualIndex + visualStart ]
		  ifFalse: [ start + visualIndex - visualStart ]
]

{ #category : 'drawing' }
BidiRun >> visualCharactersDo: aBlock [
	"Evaluate the block with each character to draw and its place in the string, from left to right. Characters that are not drawn are left out."

	self isRightToLeft
		ifTrue: [ self rightToLeftCharactersDo: aBlock ]
		ifFalse: [
			start to: stop do: [ :index | (paragraph isHidden: index) ifFalse: [ aBlock value: (paragraph string at: index) value: index ] ] ]
]

{ #category : 'places' }
BidiRun >> visualIndexOf: index [
	"Answer the place on the line of the character at this place in the string."

	^ self isRightToLeft
		  ifTrue: [ visualStart + stop - index ]
		  ifFalse: [ visualStart + index - start ]
]

{ #category : 'places' }
BidiRun >> visualRangeFrom: first to: last [
	"Answer the places on the line of those of my characters that are between these places in the string, or nil when there is none."

	| from to |
	from := first max: start.
	to := last min: stop.
	from > to ifTrue: [ ^ nil ].
	^ self isRightToLeft
		  ifTrue: [ (self visualIndexOf: to) to: (self visualIndexOf: from) ]
		  ifFalse: [ (self visualIndexOf: from) to: (self visualIndexOf: to) ]
]

{ #category : 'accessing' }
BidiRun >> visualStart [
	"Answer the place on the line of my leftmost character."

	^ visualStart
]

{ #category : 'accessing' }
BidiRun >> visualStart: anInteger [

	visualStart := anInteger
]

{ #category : 'accessing' }
BidiRun >> visualStop [
	"Answer the place on the line of my rightmost character."

	^ visualStart + self size - 1
]

{ #category : 'drawing' }
BidiRun >> visualString [
	"Answer what to draw, one character after the other from left to right: turned around and mirrored when I am from right to left, without the characters that are not drawn."

	^ String new: self size streamContents: [ :stream | self visualCharactersDo: [ :character :index | stream nextPut: character ] ]
]

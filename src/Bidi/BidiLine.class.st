"
I am one line of a paragraph. I know in which order its characters are shown, by the rules L1 to L4 of UAX #9.

There are two kinds of places. A place in the string is an index in the whole string. A visual index is a place on the line, from 1 at the left to `size` at the right. Each character of the line has one of each, also a character that is not drawn, such as a direction mark.

```smalltalk
| line |
line := (BidiParagraph rightToLeftOn: 'abc 12') line.
line runs size. ""1""
line visualIndexOf: 1. ""1""
(BidiParagraph rightToLeftOn: '1 2') line visualString. ""'2 1'""
```

To draw me, go through `runs`: they are in the order in which they are shown, from left to right, and each has one direction. To send me to a program that writes characters one after the other from left to right, use `visualString`.

For an editor: `caretAt:` and `caretsAt:` answer where the caret is for a place in the string, `caretAtVisualIndex:onRight:` is for a click, and `visualRangesFrom:to:` is for a selection.
"
Class {
	#name : 'BidiLine',
	#superclass : 'Object',
	#instVars : [
		'paragraph',
		'start',
		'stop',
		'levels',
		'runs',
		'visualRuns'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Layout',
	#package : 'Bidi',
	#tag : 'Layout'
}

{ #category : 'instance creation' }
BidiLine class >> on: aParagraph from: start to: stop [

	^ self new setParagraph: aParagraph from: start to: stop
]

{ #category : 'caret' }
BidiLine >> caretAt: index [
	"Answer the caret before the character at this place in the string. Where the direction changes there are two: this is the one of the text with the lower level, which is the text around the other one. `caretsAt:` answers both."

	^ self caretAt: index isAfterCharacter: (self levelAt: index - 1) < (self levelAt: index)
]

{ #category : 'caret' }
BidiLine >> caretAt: index isAfterCharacter: aBoolean [

	(index between: start and: stop + 1) ifFalse: [
			SubscriptOutOfBounds
				signalFor: index
				lowerBound: start
				upperBound: stop + 1
				in: self ].
	^ BidiCaret on: self index: index isAfterCharacter: aBoolean
]

{ #category : 'caret' }
BidiLine >> caretAtVisualIndex: visualIndex onRight: aBoolean [
	"Answer the caret for a click on the character at this place on the line, in its right half or in its left half. When a caret cannot stand there, as inside a letter with its marks, it goes to that side of the whole letter. On a line feed it is the last caret."

	| index |
	index := self stringIndexAt: visualIndex.
	index > self endOfText ifTrue: [ ^ self lastCaret ].
	^ aBoolean = (self levelAt: index) odd
		  ifTrue: [ self caretAt: (self caretStopBefore: index) isAfterCharacter: false ]
		  ifFalse: [ self caretAt: (self caretStopAfter: index) isAfterCharacter: true ]
]

{ #category : 'caret' }
BidiLine >> caretStopAfter: index [

	| place |
	place := index + 1.
	[ self isCaretStop: place ] whileFalse: [ place := place + 1 ].
	^ place
]

{ #category : 'caret' }
BidiLine >> caretStopBefore: index [

	| place |
	place := index.
	[ self isCaretStop: place ] whileFalse: [ place := place - 1 ].
	^ place
]

{ #category : 'caret' }
BidiLine >> caretsAt: index [
	"Answer the carets for this place in the string: one, or two where the direction changes. Text that is typed appears at one or at the other, by its own direction. The first is the one that `caretAt:` answers."

	| caret other |
	caret := self caretAt: index.
	other := self caretAt: index isAfterCharacter: caret isAfterCharacter not.
	^ caret visualIndex = other visualIndex
		  ifTrue: [ { caret } ]
		  ifFalse: [
				  {
					  caret.
					  other } ]
]

{ #category : 'accessing' }
BidiLine >> endOfText [
	"Answer the place of the last character before the one that ends the line, such as a line feed. A space where the line was cut is a part of the text."

	| end |
	end := paragraph endOfText min: stop.
	self endsWithLineSeparator ifTrue: [ end := end - 1 ].
	^ end max: start - 1
]

{ #category : 'testing' }
BidiLine >> endsWithLineSeparator [
	"Answer whether the line was cut after a character that ends a line but not the paragraph: LINE SEPARATOR, and the old line tabulation and form feed."

	^ (stop between: start and: paragraph stop - 1) and: [ #( 16r2028 16rB 16rC ) includes: (paragraph string at: stop) asInteger ]
]

{ #category : 'caret' }
BidiLine >> firstCaret [
	"Answer the caret at the beginning of the line: at the left when the paragraph is from left to right, and otherwise at the right."

	^ self caretAt: start isAfterCharacter: true
]

{ #category : 'testing' }
BidiLine >> includesPlace: index [

	^ index between: start and: stop
]

{ #category : 'caret' }
BidiLine >> isCaretStop: index [
	"The two ends of the line are always places for a caret. The end is before a line feed: the place after it is the beginning of the next line."

	index <= start ifTrue: [ ^ true ].
	index > self endOfText ifTrue: [ ^ index = (self endOfText + 1) ].
	^ paragraph isCaretStop: index
]

{ #category : 'private' }
BidiLine >> isWhiteSpaceType: aType [
	"Isolate formatting characters and the characters that rule X9 removes count as white space in rule L1."

	^ aType = WS or: [ aType = BN or: [ aType >= LRI ] ]
]

{ #category : 'caret' }
BidiLine >> lastCaret [
	"Answer the caret at the end of the line. When a line feed ends the line, it is before the line feed, so that text that is typed there stays on the line."

	^ self caretAt: self endOfText + 1 isAfterCharacter: false
]

{ #category : 'caret' }
BidiLine >> leftmostCaret [

	^ paragraph isRightToLeft
		  ifTrue: [ self lastCaret ]
		  ifFalse: [ self firstCaret ]
]

{ #category : 'accessing' }
BidiLine >> levelAt: index [
	"Answer the level on this line of the character at this place in the string. The places before and after the line have the level of the paragraph."

	(self includesPlace: index) ifFalse: [ ^ paragraph level ].
	^ levels ifNil: [ 0 ] ifNotNil: [ levels at: index - start + 1 ]
]

{ #category : 'private' }
BidiLine >> levelRuns [
	"Answer the runs in the order of the string."

	| first |
	start > stop ifTrue: [ ^ #(  ) ].
	levels ifNil: [
			^ { (BidiRun
				   in: paragraph
				   from: start
				   to: stop
				   level: 0) } ].
	first := 1.
	^ Array streamContents: [ :stream |
			  2 to: levels size do: [ :index |
					  (levels at: index) = (levels at: first) ifFalse: [
							  stream nextPut: (self newRunFrom: first to: index - 1).
							  first := index ] ].
			  stream nextPut: (self newRunFrom: first to: levels size) ]
]

{ #category : 'accessing' }
BidiLine >> levels [
	"Answer the level of each character on this line. The first is for the character at `start`."

	^ levels ifNil: [ levels := ByteArray new: self size ]
]

{ #category : 'runs' }
BidiLine >> logicalRuns [
	"Answer the runs in the order of the string."

	^ runs
]

{ #category : 'private' }
BidiLine >> newRunFrom: first to: last [

	^ BidiRun
		  in: paragraph
		  from: start + first - 1
		  to: start + last - 1
		  level: (levels at: first)
]

{ #category : 'accessing' }
BidiLine >> paragraph [

	^ paragraph
]

{ #category : 'printing' }
BidiLine >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' from ';
		print: start;
		nextPutAll: ' to ';
		print: stop
]

{ #category : 'private' }
BidiLine >> reverseRunsFrom: first to: last [

	| low high |
	low := first.
	high := last.
	[ low < high ] whileTrue: [
			visualRuns swap: low with: high.
			low := low + 1.
			high := high - 1 ]
]

{ #category : 'private' }
BidiLine >> reverseRunsFromLevel: aLevel [

	| first |
	first := nil.
	visualRuns withIndexDo: [ :run :index |
			run level >= aLevel
				ifTrue: [ first ifNil: [ first := index ] ]
				ifFalse: [
						first ifNotNil: [ self reverseRunsFrom: first to: index - 1 ].
						first := nil ] ].
	first ifNotNil: [ self reverseRunsFrom: first to: visualRuns size ]
]

{ #category : 'caret' }
BidiLine >> rightmostCaret [

	^ paragraph isRightToLeft
		  ifTrue: [ self firstCaret ]
		  ifFalse: [ self lastCaret ]
]

{ #category : 'rules' }
BidiLine >> ruleL1 [
	"The white space at the end of the line takes the level of the paragraph, and so do separators and the white space before them. So the space where a line was cut is at the end of the line, whatever the text around it is. The original types count here, not those that the other rules made."

	| type isReset offset |
	isReset := true.
	offset := start - 1.
	levels := ByteArray new: self size.
	self size to: 1 by: -1 do: [ :index |
			type := paragraph typeAt: offset + index.
			isReset := type = S or: [ type = B or: [ isReset and: [ self isWhiteSpaceType: type ] ] ].
			levels at: index put: (isReset
					 ifTrue: [ paragraph level ]
					 ifFalse: [ paragraph levelAt: offset + index ]) ]
]

{ #category : 'rules' }
BidiLine >> ruleL2 [
	"From the highest level to the lowest odd one, turn around each sequence of runs that have at least this level. A run knows itself that its characters are turned around when its level is odd."

	| visualStart highest lowestOdd |
	visualRuns := runs copy.
	highest := lowestOdd := paragraph level.
	runs ifNotEmpty: [
			highest := runs max: [ :each | each level ].
			lowestOdd := (runs min: [ :each | each level ]) bitOr: 1 ].
	highest to: lowestOdd by: -1 do: [ :level | self reverseRunsFromLevel: level ].
	visualStart := 1.
	visualRuns do: [ :each |
			each visualStart: visualStart.
			visualStart := visualStart + each size ]
]

{ #category : 'runs' }
BidiLine >> runAt: index [
	"Answer the run with the character at this place in the string."

	(self includesPlace: index) ifFalse: [
			SubscriptOutOfBounds
				signalFor: index
				lowerBound: start
				upperBound: stop
				in: self ].
	^ runs findBinary: [ :run |
			  index < run start
				  ifTrue: [ -1 ]
				  ifFalse: [
						  index > run stop
							  ifTrue: [ 1 ]
							  ifFalse: [ 0 ] ] ]
]

{ #category : 'runs' }
BidiLine >> runAtVisualIndex: visualIndex [
	"Answer the run with the character at this place on the line."

	(visualIndex between: 1 and: self size) ifFalse: [
			SubscriptOutOfBounds
				signalFor: visualIndex
				lowerBound: 1
				upperBound: self size
				in: self ].
	^ visualRuns findBinary: [ :run |
			  visualIndex < run visualStart
				  ifTrue: [ -1 ]
				  ifFalse: [
						  visualIndex > run visualStop
							  ifTrue: [ 1 ]
							  ifFalse: [ 0 ] ] ]
]

{ #category : 'runs' }
BidiLine >> runs [
	"Answer the runs in the order in which they are shown, from left to right."

	^ visualRuns
]

{ #category : 'initialization' }
BidiLine >> setParagraph: aParagraph from: startIndex to: stopIndex [

	paragraph := aParagraph.
	start := startIndex.
	stop := stopIndex.
	paragraph isPlain ifFalse: [ self ruleL1 ].
	runs := self levelRuns.
	self ruleL2
]

{ #category : 'accessing' }
BidiLine >> size [

	^ stop - start + 1
]

{ #category : 'accessing' }
BidiLine >> start [
	"Answer the place in the string of my first character."

	^ start
]

{ #category : 'accessing' }
BidiLine >> stop [
	"Answer the place in the string of my last character."

	^ stop
]

{ #category : 'accessing' }
BidiLine >> string [
	"Answer my characters in the order of the string."

	^ paragraph string copyFrom: start to: stop
]

{ #category : 'places' }
BidiLine >> stringIndexAt: visualIndex [
	"Answer the place in the string of the character at this place on the line."

	^ (self runAtVisualIndex: visualIndex) stringIndexAt: visualIndex
]

{ #category : 'places' }
BidiLine >> visualIndexOf: index [
	"Answer the place on the line, from 1 at the left, of the character at this place in the string."

	^ (self runAt: index) visualIndexOf: index
]

{ #category : 'places' }
BidiLine >> visualOrder [
	"Answer the places in the string of all my characters, in the order in which they are shown from left to right."

	^ Array new: self size streamContents: [ :stream |
			  visualRuns do: [ :run |
				  run visualStart to: run visualStop do: [ :visualIndex | stream nextPut: (run stringIndexAt: visualIndex) ] ] ]
]

{ #category : 'places' }
BidiLine >> visualRangesFrom: first to: last [
	"Answer the places on the line of the characters from `first` to `last`, as intervals from left to right. A selection that is one piece in the string can be several pieces on the line. Places outside the line are left out."

	| ranges |
	ranges := OrderedCollection new.
	visualRuns do: [ :run |
			(run visualRangeFrom: first to: last) ifNotNil: [ :range |
					ranges addLast: ((ranges isNotEmpty and: [ ranges last last + 1 = range first ])
							 ifTrue: [ ranges removeLast first to: range last ]
							 ifFalse: [ range ]) ] ].
	^ ranges asArray
]

{ #category : 'drawing' }
BidiLine >> visualString [
	"Answer the line for a program that writes one character after the other from left to right and knows nothing of directions, such as many terminals. Brackets are mirrored, and characters that are not drawn, such as direction marks, are left out."

	^ String
		  new: self size
		  streamContents: [ :stream |
		  visualRuns do: [ :run | run visualCharactersDo: [ :character :index | stream nextPut: character ] ] ]
]

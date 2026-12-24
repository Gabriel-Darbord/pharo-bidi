"
I am a place between two characters of a line, where an editor shows its caret.

`index` is the place in the string: I am before the character with this index, and text that is typed goes there. `visualIndex` is the place on the line: I am at the left edge of the character that is shown there, or at the right end of the line when it is one more than the size of the line.

Where the direction changes, one index has two places on the line: after the character before it, and before the character after it. `isAfterCharacter` says which one I am.

```smalltalk
| caret |
caret := (BidiParagraph on: 'one two') line caretAt: 1.
caret right index. ""2""
caret left. ""nil""
```

`left` and `right` answer another caret, or nil at the end of the line. They go to the next place on the screen, whatever the direction of the text is. I never change.
"
Class {
	#name : 'BidiCaret',
	#superclass : 'Object',
	#instVars : [
		'line',
		'index',
		'isAfterCharacter'
	],
	#category : 'Bidi-Layout',
	#package : 'Bidi',
	#tag : 'Layout'
}

{ #category : 'instance creation' }
BidiCaret class >> on: aLine index: index isAfterCharacter: aBoolean [
	"When the boolean is true, the caret is at the end of the character before the index, and otherwise at the beginning of the character at the index."

	^ self new setLine: aLine index: index isAfterCharacter: aBoolean
]

{ #category : 'comparing' }
BidiCaret >> = anObject [

	^ self class = anObject class and: [
		  line == anObject line and: [ index = anObject index and: [ isAfterCharacter = anObject isAfterCharacter ] ] ]
]

{ #category : 'private' }
BidiCaret >> caretAfterGoingOver: place toRight: aBoolean [

	^ (line levelAt: place) odd = aBoolean
		  ifTrue: [ line caretAt: place isAfterCharacter: false ]
		  ifFalse: [ line caretAt: place + 1 isAfterCharacter: true ]
]

{ #category : 'accessing' }
BidiCaret >> characterIndex [
	"Answer the place in the string of the character that the caret touches. It can be just outside the line."

	^ isAfterCharacter
		  ifTrue: [ index - 1 ]
		  ifFalse: [ index ]
]

{ #category : 'private' }
BidiCaret >> goOver: visualIndexes toRight: aBoolean [
	"Go over one character that is drawn, then over the marks that belong to it. Characters that are not drawn are not a step. The new caret touches the last character that it went over. When no caret may stand there up to the end of the line, it is the one at that end."

	| caret |
	visualIndexes do: [ :visualIndex |
			| place |
			place := line stringIndexAt: visualIndex.
			(caret isNotNil or: [ (line paragraph isHidden: place) not ]) ifTrue: [
					caret := self caretAfterGoingOver: place toRight: aBoolean.
					(line isCaretStop: caret index) ifTrue: [ ^ caret ] ] ].
	^ caret ifNotNil: [
			  aBoolean
				  ifTrue: [ line rightmostCaret ]
				  ifFalse: [ line leftmostCaret ] ]
]

{ #category : 'comparing' }
BidiCaret >> hash [

	^ line identityHash bitXor: index hash
]

{ #category : 'accessing' }
BidiCaret >> index [
	"Answer the place in the string: the caret is before the character with this index. At the end of the line it is one more than that of the last character."

	^ index
]

{ #category : 'accessing' }
BidiCaret >> isAfterCharacter [
	"Answer whether the caret is at the end of the character before it, and not at the beginning of the one after it."

	^ isAfterCharacter
]

{ #category : 'testing' }
BidiCaret >> isRightToLeft [
	"Answer the direction of the text that the caret touches. An editor can show it at the caret, as a small hook."

	^ (line levelAt: self characterIndex) odd
]

{ #category : 'moving' }
BidiCaret >> left [
	"Answer the next caret to the left, or nil at the end of the line."

	^ self goOver: (self visualIndex - 1 to: 1 by: -1) toRight: false
]

{ #category : 'accessing' }
BidiCaret >> line [

	^ line
]

{ #category : 'printing' }
BidiCaret >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: (isAfterCharacter
				 ifTrue: [ ' after ' ]
				 ifFalse: [ ' before ' ]);
		print: self characterIndex
]

{ #category : 'moving' }
BidiCaret >> right [
	"Answer the next caret to the right, or nil at the end of the line."

	^ self goOver: (self visualIndex to: line size) toRight: true
]

{ #category : 'initialization' }
BidiCaret >> setLine: aLine index: anInteger isAfterCharacter: aBoolean [

	line := aLine.
	index := anInteger.
	isAfterCharacter := aBoolean
]

{ #category : 'accessing' }
BidiCaret >> visualIndex [
	"Answer the place on the line, from 1 to one more than the size of the line. The caret is at the left edge of the character there."

	| place |
	place := self characterIndex.
	(line includesPlace: place) ifFalse: [
			^ place < line start = line paragraph isRightToLeft
				  ifTrue: [ line size + 1 ]
				  ifFalse: [ 1 ] ].
	^ isAfterCharacter = self isRightToLeft
		  ifTrue: [ line visualIndexOf: place ]
		  ifFalse: [ (line visualIndexOf: place) + 1 ]
]

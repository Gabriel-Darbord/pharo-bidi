"
I show a text in its right order, with a caret and a selection. The text cannot be changed: I show what the library gives to an editor.

```smalltalk
(BidiMorph on: BidiSamples titleInArabic) openInWindowLabeled: 'Arabic in English'
```

- The arrow keys move the caret to the left and to the right on the screen, and with Shift they select. Home and End go to the beginning and the end of the line.
- A click puts the caret, and moving the mouse with the button down selects. The selection is one piece of the string, so on the screen it can have several pieces.
- Where the direction changes, the caret has two places. I show the other one as a grey line.
- `showsMarks: true` shows the invisible characters with their names.
- A new width cuts the text into new lines, and I am never lower than they need.

The font must have the letters. The fonts that come with Pharo have no Arabic and no Hebrew ones. `FreeTypeFontProvider current updateFromSystem` finds those of the system, and then `defaultFont` on my class side takes one of them.
"
Class {
	#name : 'BidiMorph',
	#superclass : 'Morph',
	#instVars : [
		'layout',
		'caret',
		'anchorIndex'
	],
	#category : 'Bidi-View-View',
	#package : 'Bidi-View',
	#tag : 'View'
}

{ #category : 'accessing' }
BidiMorph class >> defaultFont [
	"Answer a font that has Arabic and Hebrew letters, when the image knows one, and otherwise the font of the text of Pharo."

	| known |
	known := FreeTypeFontProvider current families keys.
	^ #( 'Arial' 'Segoe UI' 'DejaVu Sans' 'FreeSans' 'Tahoma' )
		  detect: [ :each | known includes: each ]
		  ifFound: [ :family | LogicalFont familyName: family pointSize: 16 ]
		  ifNone: [ StandardFonts defaultFont ]
]

{ #category : 'instance creation' }
BidiMorph class >> on: aString [

	^ self onText: (BidiText on: aString)
]

{ #category : 'instance creation' }
BidiMorph class >> on: aString font: aFont width: anInteger [

	^ self onText: (BidiText on: aString) font: aFont width: anInteger
]

{ #category : 'instance creation' }
BidiMorph class >> onText: aBidiText [

	^ self onText: aBidiText font: self defaultFont width: 500
]

{ #category : 'instance creation' }
BidiMorph class >> onText: aBidiText font: aFont width: anInteger [

	^ self new setLayout: (BidiTextLayout onText: aBidiText font: aFont width: anInteger)
]

{ #category : 'accessing' }
BidiMorph >> caret [

	^ caret
]

{ #category : 'accessing' }
BidiMorph >> caret: aBidiCaret [
	"Put the caret there, and select nothing."

	caret := aBidiCaret.
	anchorIndex := caret index.
	self changed
]

{ #category : 'event handling' }
BidiMorph >> caretForEvent: anEvent [

	^ layout caretAt: anEvent position - self topLeft - self margin
]

{ #category : 'event handling' }
BidiMorph >> caretForKey: aKey [
	"Answer where the key moves the caret, or nil."

	aKey = KeyboardKey left ifTrue: [ ^ layout caretLeftOf: caret ].
	aKey = KeyboardKey right ifTrue: [ ^ layout caretRightOf: caret ].
	aKey = KeyboardKey up ifTrue: [ ^ layout caretAbove: caret ].
	aKey = KeyboardKey down ifTrue: [ ^ layout caretBelow: caret ].
	aKey = KeyboardKey home ifTrue: [ ^ caret line firstCaret ].
	aKey = KeyboardKey end ifTrue: [ ^ caret line lastCaret ].
	^ nil
]

{ #category : 'private' }
BidiMorph >> caretInNewLines [
	"The lines were cut again. Put the caret at the same place of the string, and keep the selection."

	self selectTo: ((layout lineAtIndex: caret index) line caretAt: caret index)
]

{ #category : 'drawing' }
BidiMorph >> drawCaretsOn: aCanvas at: origin [
	"The same place on the line can be after one character and before the next one, so compare the places and not the carets."

	(caret line caretsAt: caret index) do: [ :each |
			aCanvas fillRectangle: ((layout rectangleOfCaret: each) translateBy: origin) color: (each visualIndex = caret visualIndex
					 ifTrue: [ Color black ]
					 ifFalse: [ Color gray ]) ]
]

{ #category : 'drawing' }
BidiMorph >> drawOn: aCanvas [

	| origin |
	super drawOn: aCanvas.
	origin := self topLeft + self margin.
	(layout rectanglesFrom: self selectionInterval first to: self selectionInterval last) do: [ :each |
		aCanvas fillRectangle: (each translateBy: origin) color: self selectionColor ].
	layout drawOn: aCanvas at: origin color: Color black.
	self drawCaretsOn: aCanvas at: origin
]

{ #category : 'geometry' }
BidiMorph >> extent: aPoint [
	"A new width cuts the text into new lines. The height is never less than these lines need."

	| newWidth isNewWidth |
	newWidth := aPoint x rounded - (2 * self margin) max: 1.
	isNewWidth := newWidth ~= layout width.
	isNewWidth ifTrue: [ layout width: newWidth ].
	super extent: aPoint x @ (aPoint y max: layout height + (2 * self margin)).
	isNewWidth ifTrue: [ self caretInNewLines ]
]

{ #category : 'private' }
BidiMorph >> fitHeight [
	"Be as wide and as high as the text needs."

	self extent: layout width @ layout height + (2 * self margin)
]

{ #category : 'event handling' }
BidiMorph >> handlesKeyDown: anEvent [

	^ true
]

{ #category : 'event handling' }
BidiMorph >> handlesMouseDown: anEvent [

	^ true
]

{ #category : 'event handling' }
BidiMorph >> keyDown: anEvent [

	| next |
	next := self caretForKey: anEvent key.
	next ifNil: [ ^ self ].
	anEvent shiftPressed
		ifTrue: [ self selectTo: next ]
		ifFalse: [ self caret: next ]
]

{ #category : 'accessing' }
BidiMorph >> layout [

	^ layout
]

{ #category : 'accessing' }
BidiMorph >> margin [

	^ 6
]

{ #category : 'event handling' }
BidiMorph >> mouseDown: anEvent [

	self takeKeyboardFocus.
	self caret: (self caretForEvent: anEvent)
]

{ #category : 'event handling' }
BidiMorph >> mouseMove: anEvent [

	anEvent redButtonPressed ifTrue: [ self selectTo: (self caretForEvent: anEvent) ]
]

{ #category : 'selection' }
BidiMorph >> selectFrom: first to: last [
	"The caret stays on the line of the last character, but after a line feed it is on the next line."

	| line |
	self caret: ((layout lineAtIndex: first) line caretAt: first).
	line := (layout lineAtIndex: last) line.
	(line isCaretStop: last + 1) ifFalse: [ line := (layout lineAtIndex: last + 1) line ].
	self selectTo: (line caretAt: last + 1)
]

{ #category : 'selection' }
BidiMorph >> selectTo: aBidiCaret [
	"Move the caret, and select from where the selection began."

	caret := aBidiCaret.
	self changed
]

{ #category : 'selection' }
BidiMorph >> selectedString [

	^ layout text string copyFrom: self selectionInterval first to: self selectionInterval last
]

{ #category : 'accessing' }
BidiMorph >> selectionColor [

	^ Color r: 0.7 g: 0.84 b: 1
]

{ #category : 'selection' }
BidiMorph >> selectionInterval [
	"Answer the places of the selected characters in the string."

	^ (anchorIndex min: caret index) to: (anchorIndex max: caret index) - 1
]

{ #category : 'initialization' }
BidiMorph >> setLayout: aLayout [

	layout := aLayout.
	self color: Color white.
	self clipSubmorphs: true.
	self caret: layout lines first line firstCaret.
	self fitHeight
]

{ #category : 'accessing' }
BidiMorph >> showsMarks: aBoolean [

	layout showsMarks: aBoolean.
	self caretInNewLines.
	self fitHeight
]

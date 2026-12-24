"
I am one line of a `BidiTextLayout`: a `BidiLine` with the place of each character on the screen.

`edges` holds the left edge of the character at each visual index, and at the end the right edge of the last one. A line of a paragraph from right to left ends at the right side of the layout.
"
Class {
	#name : 'BidiLineLayout',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'line',
		'top',
		'edges'
	],
	#category : 'Bidi-View-View',
	#package : 'Bidi-View',
	#tag : 'View'
}

{ #category : 'instance creation' }
BidiLineLayout class >> on: aLine in: aLayout top: anInteger [

	^ self new setLine: aLine in: aLayout top: anInteger
]

{ #category : 'places' }
BidiLineLayout >> caretAtX: x [
	"Answer the caret at the nearer side of the character that is shown there. Outside the line, it is the one at that end."

	| visualIndex |
	x <= edges first ifTrue: [ ^ line leftmostCaret ].
	x >= edges last ifTrue: [ ^ line rightmostCaret ].
	visualIndex := edges findLast: [ :edge | edge <= x ].
	^ line caretAtVisualIndex: visualIndex onRight: x * 2 >= ((edges at: visualIndex) + (edges at: visualIndex + 1))
]

{ #category : 'drawing' }
BidiLineLayout >> drawMarksOn: aCanvas at: aPoint [

	line start to: line stop do: [ :place |
			(layout labelOfCharacterAt: place in: line paragraph) ifNotNil: [ :label |
					aCanvas
						drawString: label
						at: aPoint + (self originOfCharacterAt: place) + (2 @ 0)
						font: layout labelFont
						color: Color red ] ]
]

{ #category : 'drawing' }
BidiLineLayout >> drawOn: aCanvas at: aPoint color: aColor [

	line runs do: [ :run |
			run visualCharactersDo: [ :character :place |
					aCanvas
						drawString: character asString
						at: aPoint + (self originOfCharacterAt: place)
						font: layout font
						color: aColor ] ].
	layout showsMarks ifTrue: [ self drawMarksOn: aCanvas at: aPoint ]
]

{ #category : 'accessing' }
BidiLineLayout >> edges [

	^ edges
]

{ #category : 'accessing' }
BidiLineLayout >> line [

	^ line
]

{ #category : 'private' }
BidiLineLayout >> originOfCharacterAt: place [

	^ (edges at: (line visualIndexOf: place)) @ top
]

{ #category : 'initialization' }
BidiLineLayout >> placeCharacters [
	"Go over the line from left to right."

	| left |
	edges := Array new: line size + 1.
	left := 0.
	line visualOrder withIndexDo: [ :place :visualIndex |
			edges at: visualIndex put: left.
			left := left + (layout widthOfCharacterAt: place in: line paragraph) ].
	edges at: line size + 1 put: left.
	line paragraph isRightToLeft ifTrue: [ edges := edges collect: [ :each | each + layout width - left ] ]
]

{ #category : 'places' }
BidiLineLayout >> rectangleOfCaret: aCaret [

	^ (edges at: aCaret visualIndex) @ top extent: 1 @ layout lineHeight
]

{ #category : 'places' }
BidiLineLayout >> rectanglesFrom: first to: last [
	"Answer the parts of a selection on this line, without those that have no width, such as the end of a paragraph."

	^ (line visualRangesFrom: first to: last)
		  collect: [ :range | (edges at: range first) @ top corner: (edges at: range last + 1) @ (top + layout lineHeight) ]
		  thenReject: [ :each | each width = 0 ]
]

{ #category : 'initialization' }
BidiLineLayout >> setLine: aLine in: aLayout top: anInteger [

	line := aLine.
	layout := aLayout.
	top := anInteger.
	self placeCharacters
]

{ #category : 'accessing' }
BidiLineLayout >> top [

	^ top
]

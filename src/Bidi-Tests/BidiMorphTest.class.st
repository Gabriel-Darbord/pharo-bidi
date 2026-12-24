"
I test the caret and the selection of a `BidiMorph`, with keys and clicks, and that it draws itself.
"
Class {
	#name : 'BidiMorphTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-View',
	#package : 'Bidi-Tests',
	#tag : 'View'
}

{ #category : 'helpers' }
BidiMorphTest >> morphOn: aString width: anInteger [

	^ BidiMorph on: aString font: StandardFonts defaultFont width: anInteger
]

{ #category : 'helpers' }
BidiMorphTest >> press: aKey shift: aBoolean in: aMorph [

	aMorph keyDown: (KeyboardEvent new
			 setType: #keyDown
			 buttons: (aBoolean
					  ifTrue: [ 8 ]
					  ifFalse: [ 0 ])
			 position: 0 @ 0
			 keyValue: 0
			 hand: nil
			 stamp: 0;
			 key: aKey;
			 yourself)
]

{ #category : 'tests' }
BidiMorphTest >> testDraws [
	"More colours than the background and the selection are on the form: the letters."

	BidiSamples all do: [ :each |
			| morph form |
			morph := self morphOn: each value width: 300.
			morph selectFrom: 2 to: 12.
			form := morph imageForm.
			self assert: form extent equals: morph extent.
			self assert: form colorsUsed size > 2 ]
]

{ #category : 'tests' }
BidiMorphTest >> testKeysMoveTheCaret [

	| morph |
	morph := self morphOn: 'abc' width: 300.
	self assert: morph caret index equals: 1.
	self press: KeyboardKey right shift: false in: morph.
	self assert: morph caret index equals: 2.
	self press: KeyboardKey end shift: false in: morph.
	self assert: morph caret index equals: 4.
	self press: KeyboardKey home shift: false in: morph.
	self assert: morph caret index equals: 1.
	self assertEmpty: morph selectedString
]

{ #category : 'tests' }
BidiMorphTest >> testLeftGoesForwardFromRightToLeft [

	| morph |
	morph := self morphOn: BidiSamples hebrewArticle width: 300.
	self press: KeyboardKey left shift: false in: morph.
	self assert: morph caret index equals: 2
]

{ #category : 'tests' }
BidiMorphTest >> testOtherKeysDoNothing [

	| morph |
	morph := self morphOn: 'abc' width: 300.
	self press: KeyboardKey escape shift: false in: morph.
	self assert: morph caret index equals: 1.
	self press: KeyboardKey up shift: false in: morph.
	self assert: morph caret index equals: 1
]

{ #category : 'tests' }
BidiMorphTest >> testSelectionStaysWhenTheWidthChanges [

	| morph selected |
	morph := self morphOn: BidiSamples hebrewArticle width: 300.
	morph selectFrom: 10 to: 40.
	selected := morph selectedString.
	self assert: selected equals: (BidiSamples hebrewArticle copyFrom: 10 to: 40).
	morph extent: 150 @ 500.
	self assert: morph selectedString equals: selected.
	self assert: (morph layout lines anySatisfy: [ :each | each line == morph caret line ])
]

{ #category : 'tests' }
BidiMorphTest >> testShiftSelects [

	| morph |
	morph := self morphOn: BidiSamples hebrewArticle width: 300.
	3 timesRepeat: [ self press: KeyboardKey left shift: true in: morph ].
	self assert: morph selectedString equals: (BidiSamples hebrewArticle first: 3).
	self press: KeyboardKey left shift: false in: morph.
	self assertEmpty: morph selectedString
]

{ #category : 'tests' }
BidiMorphTest >> testShowsMarks [

	| morph width |
	morph := self morphOn: BidiSamples titleInArabicIsolated width: 600.
	width := morph layout lines first edges last.
	morph showsMarks: true.
	self assert: morph layout lines first edges last > width
]

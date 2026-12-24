"
I check whether a piece of Pharo code looks like what it does, in a program that shows it as plain text by the Unicode Bidirectional Algorithm: a browser, a review on a web site, an editor.

```smalltalk
| mark code |
mark := 16r202E asCharacter asString.
code := BidiCode on: 'open ""' , mark , ' ."" ^ false'.
code problems size. ""1""
code problems first description. ""'RLO changes the order of the text after its comment'""
```

I say three things:

- an explicit mark, such as RLO, has an effect outside the comment or the string where it stands. Section 5.1.6 of UTS #55 asks for this warning.
- an invisible character stands outside comments and strings. Pharo compiles such code when the character is a letter, such as HANGUL FILLER: a variable can then have a name that nobody sees.
- the parts of a line are shown in another order than they have, or one inside another. This also happens without any mark, for example in an array of two Hebrew strings.

A mark whose effect stays inside its comment or its string is no problem. To see all marks, ask `marks`.

`BidiCode class>>problemsInSystem` checks the methods and the class comments of the whole image. The rule `BidiCodeRule` shows the same problems in the tools of Pharo.
"
Class {
	#name : 'BidiCode',
	#superclass : 'Object',
	#instVars : [
		'source',
		'origin',
		'isCode'
	],
	#category : 'Bidi-Code-Model',
	#package : 'Bidi-Code',
	#tag : 'Model'
}

{ #category : 'instance creation' }
BidiCode class >> on: aString [
	"The string is a method, or code such as in a Playground. It needs not compile."

	^ self new setSource: aString origin: nil isCode: true
]

{ #category : 'instance creation' }
BidiCode class >> onCommentOf: aClass [
	"A class comment is only text. There, an explicit mark is a problem when it has no end on its line."

	^ self new setSource: aClass comment asString origin: aClass isCode: false
]

{ #category : 'instance creation' }
BidiCode class >> onMethod: aCompiledMethod [

	^ self new setSource: aCompiledMethod sourceCode origin: aCompiledMethod isCode: true
]

{ #category : 'searching' }
BidiCode class >> problemsInClass: aClass [
	"Check the class comment and the methods of both sides."

	^ Array streamContents: [ :stream |
			  stream nextPutAll: (self onCommentOf: aClass) problems.
			  {
				  aClass.
				  aClass classSide } do: [ :each | each localMethods do: [ :method | stream nextPutAll: (self onMethod: method) problems ] ] ]
]

{ #category : 'searching' }
BidiCode class >> problemsInPackage: aPackage [
	"Check the classes of the package, and the methods that it adds to classes of other packages."

	^ (aPackage definedClasses flatCollect: [ :each | self problemsInClass: each ] as: Array)
	  , (aPackage extensionMethods flatCollect: [ :each | (self onMethod: each) problems ] as: Array)
]

{ #category : 'searching' }
BidiCode class >> problemsInSystem [
	"Check all classes and traits of the image. This takes some seconds."

	^ self class environment allClassesAndTraits flatCollect: [ :each | self problemsInClass: each ] as: Array
]

{ #category : 'accessing' }
BidiCode >> atoms [

	^ (BidiCodeScanner on: source) atoms
]

{ #category : 'testing' }
BidiCode >> canHaveProblems [
	"A string whose characters all have one byte has no letter from right to left, and SOFT HYPHEN is the only invisible character that it can hold."

	^ source isWideString or: [ source includes: 16rAD asCharacter ]
]

{ #category : 'accessing' }
BidiCode >> marks [
	"Answer all invisible characters of the source, also those that are no problem."

	^ (BidiMarkFinder on: source) marks
]

{ #category : 'accessing' }
BidiCode >> origin [
	"Answer the method or the class I come from, or nil."

	^ origin
]

{ #category : 'printing' }
BidiCode >> printOn: aStream [

	origin ifNil: [ super printOn: aStream ] ifNotNil: [ aStream print: origin ]
]

{ #category : 'private' }
BidiCode >> problemAt: aMark description: aFormat [
	"{1} in the format stands for the name of the mark."

	^ BidiCodeProblem
		  in: self
		  from: aMark index
		  to: aMark index
		  description: (aFormat format: { aMark name })
]

{ #category : 'checking' }
BidiCode >> problems [
	"Most sources need no look at each character: see `canHaveProblems`."

	self canHaveProblems ifFalse: [ ^ #(  ) ].
	^ isCode
		  ifTrue: [ self problemsOfCode ]
		  ifFalse: [
			  (BidiMarkFinder on: source) unterminatedMarks collect: [ :mark |
				  self problemAt: mark description: '{1} has no end on its line' ] ]
]

{ #category : 'private' }
BidiCode >> problemsOfCode [
	"Go through the lines with their atoms. Where a mark is the problem, the order of the line is one too: only the mark is told."

	| atoms next |
	atoms := self atoms.
	next := 1.
	^ Array streamContents: [ :stream |
			  (BidiText on: source level: 0) paragraphs do: [ :paragraph |
					  | line problems first |
					  first := next.
					  [ next <= atoms size and: [ (atoms at: next) start <= paragraph stop ] ] whileTrue: [ next := next + 1 ].
					  line := atoms copyFrom: first to: next - 1.
					  problems := self problemsOfMarksIn: line.
					  (problems isEmpty and: [ paragraph isPlain not ]) ifTrue: [ problems := self problemsOfOrderOf: line in: paragraph line ].
					  stream nextPutAll: problems ] ]
]

{ #category : 'private' }
BidiCode >> problemsOfMarksIn: atoms [
	"Nothing after the last atom of a line can change its place."

	^ Array streamContents: [ :stream |
			  atoms do: [ :atom |
					  | finder |
					  finder := BidiMarkFinder on: source from: atom start to: atom stop.
					  atom isText
						  ifFalse: [
						  finder marks do: [ :mark | stream nextPut: (self problemAt: mark description: '{1} stands outside comments and strings') ] ]
						  ifTrue: [
								  atom == atoms last ifFalse: [
										  finder unterminatedMarks do: [ :mark |
											  stream nextPut: (self problemAt: mark description: '{1} changes the order of the text after its ' , atom kind) ] ] ] ] ]
]

{ #category : 'private' }
BidiCode >> problemsOfOrderOf: atoms in: aLine [
	"Each atom must be one piece on the line, at the right of the one before it. Tell only the first that is not: it moves the others too."

	| last |
	last := 0.
	atoms do: [ :atom |
			| ranges |
			ranges := aLine visualRangesFrom: atom start to: atom stop.
			(ranges size = 1 and: [ ranges first first > last ]) ifFalse: [
					^ { (BidiCodeProblem
						   in: self
						   from: atom start
						   to: atom stop
						   description: 'the parts of the line are shown in another order') } ].
			last := ranges first last ].
	^ #(  )
]

{ #category : 'initialization' }
BidiCode >> setSource: aString origin: anObject isCode: aBoolean [

	source := aString.
	origin := anObject.
	isCode := aBoolean
]

{ #category : 'accessing' }
BidiCode >> source [

	^ source
]

{ #category : 'accessing' }
BidiCode >> visibleSource [
	"Answer the source with the names of its invisible characters."

	^ (BidiMarkFinder on: source) visibleString
]

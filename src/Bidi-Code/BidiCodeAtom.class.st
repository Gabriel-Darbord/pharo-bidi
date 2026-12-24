"
I am a part of a line of code that must not be split when the line is shown, and that must stay between its neighbours. UTS #55 calls it an atom: https://www.unicode.org/reports/tr55/#Atoms.

My kind is #comment or #string for the text between the quotes on one line, #word for a name, a number or a keyword, and #sign for any other character. Spaces make no atom.
"
Class {
	#name : 'BidiCodeAtom',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'start',
		'stop'
	],
	#category : 'Bidi-Code-Model',
	#package : 'Bidi-Code',
	#tag : 'Model'
}

{ #category : 'instance creation' }
BidiCodeAtom class >> kind: aSymbol from: start to: stop [

	^ self new setKind: aSymbol from: start to: stop
]

{ #category : 'testing' }
BidiCodeAtom >> isText [
	"Answer whether I am the text of a comment or of a string."

	^ #( comment string ) includes: kind
]

{ #category : 'accessing' }
BidiCodeAtom >> kind [

	^ kind
]

{ #category : 'printing' }
BidiCodeAtom >> printOn: aStream [

	aStream
		nextPutAll: kind;
		nextPutAll: ' from ';
		print: start;
		nextPutAll: ' to ';
		print: stop
]

{ #category : 'initialization' }
BidiCodeAtom >> setKind: aSymbol from: first to: last [

	kind := aSymbol.
	start := first.
	stop := last
]

{ #category : 'accessing' }
BidiCodeAtom >> start [

	^ start
]

{ #category : 'accessing' }
BidiCodeAtom >> stop [

	^ stop
]

"
I am a place in the code that can look different from what it is. A `BidiCode` makes me. My `description` says why, and `visibleLine` answers the line with the names of the invisible characters.
"
Class {
	#name : 'BidiCodeProblem',
	#superclass : 'Object',
	#instVars : [
		'code',
		'start',
		'stop',
		'description'
	],
	#category : 'Bidi-Code-Model',
	#package : 'Bidi-Code',
	#tag : 'Model'
}

{ #category : 'instance creation' }
BidiCodeProblem class >> in: aCode from: start to: stop description: aString [

	^ self new
		  setCode: aCode
		  from: start
		  to: stop
		  description: aString
]

{ #category : 'accessing' }
BidiCodeProblem >> code [

	^ code
]

{ #category : 'accessing' }
BidiCodeProblem >> description [

	^ description
]

{ #category : 'printing' }
BidiCodeProblem >> printOn: aStream [

	aStream
		print: code;
		nextPutAll: ', ';
		print: start;
		nextPutAll: ': ';
		nextPutAll: description
]

{ #category : 'initialization' }
BidiCodeProblem >> setCode: aCode from: first to: last description: aString [

	code := aCode.
	start := first.
	stop := last.
	description := aString
]

{ #category : 'accessing' }
BidiCodeProblem >> start [

	^ start
]

{ #category : 'accessing' }
BidiCodeProblem >> stop [

	^ stop
]

{ #category : 'accessing' }
BidiCodeProblem >> visibleLine [
	"Answer the line of the code with the names of its invisible characters."

	| paragraph |
	paragraph := (BidiText on: code source) paragraphAt: start.
	^ (BidiMarkFinder on: code source from: paragraph start to: paragraph endOfText) visibleString
]

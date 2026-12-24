"
I show the problems of a `BidiCode` as critiques of a method, in the browser and in each tool that runs the rules of Renraku.
"
Class {
	#name : 'BidiCodeRule',
	#superclass : 'ReAbstractRule',
	#category : 'Bidi-Code-Critiques',
	#package : 'Bidi-Code',
	#tag : 'Critiques'
}

{ #category : 'testing - interest' }
BidiCodeRule class >> checksMethod [

	^ true
]

{ #category : 'accessing' }
BidiCodeRule class >> group [

	^ self potentialBugsGroup
]

{ #category : 'accessing' }
BidiCodeRule class >> rationale [

	^ 'Invisible direction marks, or letters from right to left, change the order in which a browser or an editor shows this line. See https://www.unicode.org/reports/tr55/'
]

{ #category : 'accessing' }
BidiCodeRule class >> ruleName [

	^ 'Code can look different from what it does'
]

{ #category : 'accessing' }
BidiCodeRule class >> severity [

	^ 'error'
]

{ #category : 'running' }
BidiCodeRule >> check: aMethod forCritiquesDo: aBlock [

	(BidiCode onMethod: aMethod) problems do: [ :problem |
			aBlock cull: (ReTrivialCritique
					 withAnchor: (ReIntervalSourceAnchor entity: aMethod interval: (problem start to: problem stop))
					 by: self
					 hint: problem description) ]
]

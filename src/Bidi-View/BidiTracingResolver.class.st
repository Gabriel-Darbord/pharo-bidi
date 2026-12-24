"
I apply the rules as my superclass does, and write down in a `BidiTrace` for each character what each rule changed. To see that, I compare the types and the levels before and after each rule, so I am slow. I am for the inspector.
"
Class {
	#name : 'BidiTracingResolver',
	#superclass : 'BidiResolver',
	#instVars : [
		'traces'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-View-Inspector',
	#package : 'Bidi-View',
	#tag : 'Inspector'
}

{ #category : 'resolving' }
BidiTracingResolver >> apply: aRule to: aSequence [

	| typesBefore levelsBefore name |
	typesBefore := aSequence types copy.
	levelsBefore := levels copy.
	super apply: aRule to: aSequence.
	name := self nameOfRule: aRule.
	1 to: aSequence size do: [ :index |
			| place trace |
			place := aSequence positionAt: index.
			trace := traces at: place.
			(typesBefore at: index) = (aSequence types at: index) ifFalse: [
				trace addStep: name from: (BidiTypes nameOf: (typesBefore at: index)) to: (BidiTypes nameOf: (aSequence types at: index)) ].
			(levelsBefore at: place) = (levels at: place) ifFalse: [
					trace addStep: name from: (levelsBefore at: place) printString to: (levels at: place) printString.
					trace level: (levels at: place) by: name ] ]
]

{ #category : 'private' }
BidiTracingResolver >> nameOfRule: aSelector [
	"The selector ruleX5a: is for the rule X5a."

	^ (aSelector allButFirst: 'rule' size) copyWithout: $:
]

{ #category : 'resolving' }
BidiTracingResolver >> resolveRemovedCharacters [

	super resolveRemovedCharacters.
	traces withIndexDo: [ :trace :index |
		(self ruleX9: (originalTypes at: index)) ifTrue: [ trace level: (levels at: index) by: 'X9' ] ]
]

{ #category : 'rules - explicit levels' }
BidiTracingResolver >> ruleX1 [
	"The rule that gave a character its embedding level is the one for its type. An override also changed the type."

	super ruleX1.
	traces := (1 to: originalTypes size) collect: [ :index |
			          | trace rule |
			          rule := self nameOfRule: (ExplicitRules at: (originalTypes at: index)).
			          trace := BidiTrace index: index character: (string at: offset + index) type: (originalTypes at: index).
			          trace level: (levels at: index) by: rule.
			          (types at: index) = (originalTypes at: index) ifFalse: [
				          trace addStep: rule from: (BidiTypes nameOf: (originalTypes at: index)) to: (BidiTypes nameOf: (types at: index)) ].
			          trace ]
]

{ #category : 'accessing' }
BidiTracingResolver >> traces [

	^ traces
]

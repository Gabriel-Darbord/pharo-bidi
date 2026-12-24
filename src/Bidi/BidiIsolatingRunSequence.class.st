"
I am an isolating run sequence, definition BD13 of UAX #9: the part of a paragraph whose characters have an effect on each other in the rules W1 to W7, N0 to N2, I1 and I2. An isolate inside me is not a part of me, only the characters that begin and end it.

I have one method for each of these rules, with its name: `ruleW1`, `ruleN0` and so on. Read them with sections 3.3.4 to 3.3.6 of https://www.unicode.org/reports/tr9/ beside. `BidiResolver` makes me and applies the rules in order.

The characters that rule X9 removes are not in me, so a rule finds its neighbours as the text of the rule says. `positions` holds the place in the paragraph of each of my characters, and `types` their types, which the rules change. `sos` and `eos` are the types that rule X10 gives to the places before and after me.

```smalltalk
| resolver |
resolver := BidiResolver on: 'abc (def)' level: 0.
resolver ruleX1.
resolver isolatingRunSequences first size. ""9""
```
"
Class {
	#name : 'BidiIsolatingRunSequence',
	#superclass : 'Object',
	#instVars : [
		'resolver',
		'level',
		'sos',
		'eos',
		'runs',
		'positions',
		'types',
		'size'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Algorithm',
	#package : 'Bidi',
	#tag : 'Algorithm'
}

{ #category : 'accessing' }
BidiIsolatingRunSequence class >> maximumOfOpenBrackets [
	"The size of the stack in definition BD16."

	^ 63
]

{ #category : 'instance creation' }
BidiIsolatingRunSequence class >> on: aResolver level: anInteger sos: aType [

	^ self new setResolver: aResolver level: anInteger sos: aType
]

{ #category : 'building' }
BidiIsolatingRunSequence >> addRunFrom: start to: stop [
	"Add a level run, as places in the paragraph."

	runs
		addLast: start;
		addLast: stop
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> bracketPairs [
	"BD16: answer the pairs of brackets, in the order of their opening brackets. When more brackets are open than the stack of the definition can hold, there is no pair at all.
	A pair is made at its opening bracket and tells later whether it was closed. So the pairs need no sort. While a bracket is open, it hears of the strong types, for rule N0."

	| characters open pairs codePoint type |
	characters := BidiCharacters current.
	open := OrderedCollection new.
	pairs := OrderedCollection new.
	1 to: size do: [ :index |
			type := types at: index.
			(type <= AN and: [ open isNotEmpty ]) ifTrue: [ open last addStrong: type ].
			(type = ON and: [ characters isBracket: (codePoint := resolver codePointAt: (positions at: index)) ]) ifTrue: [
					(characters identityOfOpening: codePoint)
						ifNil: [ self closeBracketAt: index identity: (characters identityOfClosing: codePoint) in: open ]
						ifNotNil: [ :identity |
								open size = self class maximumOfOpenBrackets ifTrue: [ ^ #(  ) ].
								open addLast: (pairs addLast: (BidiBracketPair opening: index identity: identity)) ] ] ].
	^ pairs select: [ :each | each isPaired ]
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> closeBracketAt: index identity: codePoint in: open [
	"Look for the last open bracket that this one closes. The brackets opened after it stay without a pair. When none fits, nothing changes."

	| place |
	place := open findLast: [ :each | each identity = codePoint ].
	place = 0 ifTrue: [ ^ self ].
	(open at: place) closing: index.
	[ open size >= place ] whileTrue: [
			| inner |
			inner := open removeLast.
			open ifNotEmpty: [ open last addStrongsOf: inner ] ]
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> embeddingType [
	"Answer L or R, the direction of my level. The rules call it e."

	^ resolver typeOfLevel: level
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> eos [

	^ eos
]

{ #category : 'building' }
BidiIsolatingRunSequence >> eos: aType [

	eos := aType
]

{ #category : 'building' }
BidiIsolatingRunSequence >> gather [
	"Put my characters side by side, without those that rule X9 removes."

	| length type paragraphTypes |
	length := 0.
	runs pairsDo: [ :start :stop | length := length + stop - start + 1 ].
	positions := WordArray new: length.
	types := ByteArray new: length.
	paragraphTypes := resolver types.
	size := 0.
	runs pairsDo: [ :start :stop |
			start to: stop do: [ :position |
					type := paragraphTypes at: position.
					(type = BN or: [ type >= LRE ]) ifFalse: [
							size := size + 1.
							positions at: size put: position.
							types at: size put: type ] ] ]
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> level [

	^ level
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> positionAt: index [
	"Answer the place in the paragraph of my character at this index."

	^ positions at: index
]

{ #category : 'rules - levels' }
BidiIsolatingRunSequence >> ruleI1 [
	"At an even level, R goes up one level and numbers go up two."

	| type |
	level odd ifTrue: [ ^ self ].
	1 to: size do: [ :index |
			type := types at: index.
			type = L ifFalse: [
					resolver levelAt: (positions at: index) put: level + (type = R
							 ifTrue: [ 1 ]
							 ifFalse: [ 2 ]) ] ]
]

{ #category : 'rules - levels' }
BidiIsolatingRunSequence >> ruleI2 [
	"At an odd level, L and numbers go up one level."

	level even ifTrue: [ ^ self ].
	1 to: size do: [ :index | (types at: index) = R ifFalse: [ resolver levelAt: (positions at: index) put: level + 1 ] ]
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> ruleN0 [
	"The two brackets of a pair take one direction. It is the embedding direction when there is a strong type of that direction between them. When there are only strong types of the other direction, it is the direction of the last strong type before the opening bracket: the text of the rule comes to that in its steps c1 and c2. With no strong type between them, the brackets stay neutral."

	| embedding context next type |
	embedding := self embeddingType.
	context := sos.
	next := 1.
	self bracketPairs do: [ :pair |
			[ next < pair opening ] whileTrue: [
					type := types at: next.
					type <= AN ifTrue: [ context := self strongTypeOf: type ].
					next := next + 1 ].
			pair hasStrong ifTrue: [
					type := (pair hasStrong: embedding)
						        ifTrue: [ embedding ]
						        ifFalse: [ context ].
					self
						setBracketAt: pair opening type: type;
						setBracketAt: pair closing type: type ] ]
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> ruleN1 [
	"Neutrals and isolate formatting characters between two strong types of the same direction take that direction. Numbers count as R."

	| before after index end type |
	before := sos.
	index := 1.
	[ index <= size ] whileTrue: [
			type := types at: index.
			type <= AN
				ifTrue: [
						before := self strongTypeOf: type.
						index := index + 1 ]
				ifFalse: [
						end := index.
						[ end < size and: [ (types at: end + 1) > AN ] ] whileTrue: [ end := end + 1 ].
						after := end = size
							         ifTrue: [ eos ]
							         ifFalse: [ self strongTypeOf: (types at: end + 1) ].
						before = after ifTrue: [ types from: index to: end put: before ].
						index := end + 1 ] ]
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> ruleN2 [
	"The neutrals that are left take the embedding direction."

	| embedding |
	embedding := self embeddingType.
	1 to: size do: [ :index | (types at: index) > AN ifTrue: [ types at: index put: embedding ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW1 [
	"A nonspacing mark takes the type of the character before it, or ON after an isolate initiator or a PDI."

	| previous type |
	previous := sos.
	1 to: size do: [ :index |
			type := types at: index.
			type = NSM ifTrue: [
					type := (previous between: LRI and: PDI)
						        ifTrue: [ ON ]
						        ifFalse: [ previous ].
					types at: index put: type ].
			previous := type ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW2 [
	"A European number becomes an Arabic number when the last strong type before it is AL."

	| strong type |
	strong := sos.
	1 to: size do: [ :index |
			type := types at: index.
			type <= AL ifTrue: [ strong := type ].
			(type = EN and: [ strong = AL ]) ifTrue: [ types at: index put: AN ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW3 [
	"AL becomes R."

	1 to: size do: [ :index | (types at: index) = AL ifTrue: [ types at: index put: R ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW4 [
	"One separator between two numbers takes their type: a common separator when both numbers have the same type, a European separator when both are European."

	| type before |
	2 to: size - 1 do: [ :index |
			type := types at: index.
			(type = CS or: [ type = ES ]) ifTrue: [
					before := types at: index - 1.
					((before = EN or: [ before = AN and: [ type = CS ] ]) and: [ (types at: index + 1) = before ]) ifTrue: [
						types at: index put: before ] ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW5 [
	"European terminators beside European numbers become European numbers."

	| index end |
	index := 1.
	[ index <= size ] whileTrue: [
			(types at: index) = ET
				ifFalse: [ index := index + 1 ]
				ifTrue: [
						end := index.
						[ end < size and: [ (types at: end + 1) = ET ] ] whileTrue: [ end := end + 1 ].
						((index > 1 and: [ (types at: index - 1) = EN ]) or: [ end < size and: [ (types at: end + 1) = EN ] ]) ifTrue: [
							types from: index to: end put: EN ].
						index := end + 1 ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW6 [
	"The separators and terminators that are left become ON."

	1 to: size do: [ :index | ((types at: index) between: ES and: CS) ifTrue: [ types at: index put: ON ] ]
]

{ #category : 'rules - weak types' }
BidiIsolatingRunSequence >> ruleW7 [
	"A European number becomes L when the last strong type before it is L."

	| strong type |
	strong := sos.
	1 to: size do: [ :index |
			type := types at: index.
			type <= R ifTrue: [ strong := type ].
			(type = EN and: [ strong = L ]) ifTrue: [ types at: index put: L ] ]
]

{ #category : 'rules - neutral types' }
BidiIsolatingRunSequence >> setBracketAt: index type: aType [
	"The nonspacing marks after the bracket follow it. They are those that were NSM before rule W1."

	| next |
	types at: index put: aType.
	next := index + 1.
	[ next <= size and: [ (resolver types at: (positions at: next)) = NSM ] ] whileTrue: [
			types at: next put: aType.
			next := next + 1 ]
]

{ #category : 'initialization' }
BidiIsolatingRunSequence >> setResolver: aResolver level: anInteger sos: aType [

	resolver := aResolver.
	level := anInteger.
	sos := aType.
	runs := OrderedCollection new: 2
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> size [

	size ifNil: [ self gather ].
	^ size
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> sos [

	^ sos
]

{ #category : 'private' }
BidiIsolatingRunSequence >> strongTypeOf: aType [
	"In the rules N0 to N2, numbers count as R. Rule W3 left no AL."

	^ aType = L
		  ifTrue: [ L ]
		  ifFalse: [ R ]
]

{ #category : 'accessing' }
BidiIsolatingRunSequence >> types [
	"Answer the types of my characters as the last rule left them. Take a copy to keep them."

	^ types
]

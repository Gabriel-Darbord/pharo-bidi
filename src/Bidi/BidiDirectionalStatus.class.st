"
I am an entry of the directional status stack of rules X1 to X8 of UAX #9: what holds inside one embedding, override or isolate, or in the paragraph around them.

- `level`: the embedding level;
- `override`: the type that all characters take, L or R as `BidiTypes` numbers them, or nil when they keep their own;
- `isIsolate`: whether an isolate began this entry.

```smalltalk
(BidiDirectionalStatus level: 1 override: nil isIsolate: true) nextEvenLevel. ""2""
```
"
Class {
	#name : 'BidiDirectionalStatus',
	#superclass : 'Object',
	#instVars : [
		'level',
		'override',
		'isIsolate'
	],
	#category : 'Bidi-Algorithm',
	#package : 'Bidi',
	#tag : 'Algorithm'
}

{ #category : 'instance creation' }
BidiDirectionalStatus class >> level: anInteger override: aType isIsolate: aBoolean [

	^ self new setLevel: anInteger override: aType isIsolate: aBoolean
]

{ #category : 'testing' }
BidiDirectionalStatus >> isIsolate [

	^ isIsolate
]

{ #category : 'accessing' }
BidiDirectionalStatus >> level [

	^ level
]

{ #category : 'accessing' }
BidiDirectionalStatus >> nextEvenLevel [
	"Answer the least even level greater than mine."

	^ level + 2 bitClear: 1
]

{ #category : 'accessing' }
BidiDirectionalStatus >> nextOddLevel [
	"Answer the least odd level greater than mine."

	^ level + 1 bitOr: 1
]

{ #category : 'accessing' }
BidiDirectionalStatus >> override [

	^ override
]

{ #category : 'initialization' }
BidiDirectionalStatus >> setLevel: anInteger override: aType isIsolate: aBoolean [

	level := anInteger.
	override := aType.
	isIsolate := aBoolean
]

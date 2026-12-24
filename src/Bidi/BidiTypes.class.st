"
I name the values of the property Bidi_Class, the bidirectional character types of table 4 of UAX #9. A class that has me among its shared pools writes `EN` as the text of the rules does.

A type is a small integer, so that the types of a text fit in a ByteArray. The order of the types is part of the code: neighbours answer a question together.

- `L` to `BN`: the strong and the weak types;
- `B` to `PDI`: the types that the rules call NI, neutral or isolate formatting character;
- `LRI` to `FSI`: the isolate initiators;
- `BN`, and `LRE` to `PDF`: what rule X9 removes.

```smalltalk
BidiTypes nameOf: 4. ""#EN""
BidiTypes names size. ""23""
```
"
Class {
	#name : 'BidiTypes',
	#superclass : 'SharedPool',
	#classVars : [
		'AL',
		'AN',
		'B',
		'BN',
		'CS',
		'EN',
		'ES',
		'ET',
		'FSI',
		'L',
		'LRE',
		'LRI',
		'LRO',
		'NSM',
		'ON',
		'PDF',
		'PDI',
		'R',
		'RLE',
		'RLI',
		'RLO',
		'S',
		'WS'
	],
	#category : 'Bidi-Data',
	#package : 'Bidi',
	#tag : 'Data'
}

{ #category : 'class initialization' }
BidiTypes class >> initialize [

	self typeNames keysAndValuesDo: [ :index :each | self classVarNamed: each put: index ]
]

{ #category : 'accessing' }
BidiTypes class >> nameOf: aType [

	^ self typeNames at: aType
]

{ #category : 'accessing' }
BidiTypes class >> typeNamed: aString [

	^ self typeNames indexOf: aString asSymbol ifAbsent: [ NotFound signalFor: aString ]
]

{ #category : 'accessing' }
BidiTypes class >> typeNames [
	"Answer the short names of the types, as the Unicode Character Database writes them. The place of a name is the integer of the type."

	^ #( L R AL EN AN ES ET CS NSM BN B S WS ON LRI RLI FSI PDI LRE RLE LRO RLO PDF )
]

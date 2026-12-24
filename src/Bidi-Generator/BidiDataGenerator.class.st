"
I read the files of the Unicode Character Database and write the methods of `BidiData`.

`directory` holds the files of one Unicode version, at the paths they have on unicode.org. The directory `data` of the repository has one for the version in use. This writes the methods again:

```smalltalk
(BidiDataGenerator on: 'data/18.0.0' asFileReference) generate
```

`scripts/fetch-unicode-data.sh` downloads the files of another version.
"
Class {
	#name : 'BidiDataGenerator',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'types',
		'values',
		'mirrors',
		'openings'
	],
	#pools : [
		'BidiTypes'
	],
	#category : 'Bidi-Generator',
	#package : 'Bidi-Generator'
}

{ #category : 'instance creation' }
BidiDataGenerator class >> on: aFileReference [

	^ self new setDirectory: aFileReference
]

{ #category : 'accessing' }
BidiDataGenerator >> bytes [
	"Answer the data before it is compressed. It depends only on the files. The comment of BidiData says what is in it."

	self
		readTypes;
		readFlags;
		readMirrors.
	^ ByteArray streamContents: [ :stream |
			  self
				  writeRunsOn: stream;
				  writeMirrorsOn: stream;
				  writeOpeningsOn: stream ]
]

{ #category : 'reading' }
BidiDataGenerator >> codePointsIn: aString [
	"Answer the code points that the first field of a line names, such as '0041..005A'."

	| ends |
	ends := (aString splitOn: '..') collect: [ :each | Integer readFrom: each trimBoth base: 16 ].
	^ ends first to: ends last
]

{ #category : 'reading' }
BidiDataGenerator >> codePointsWith: aProperty in: path [

	| codePoints |
	codePoints := Set new.
	self fieldsIn: path do: [ :fields | fields second = aProperty ifTrue: [ codePoints addAll: (self codePointsIn: fields first) ] ].
	^ codePoints
]

{ #category : 'generating' }
BidiDataGenerator >> compile: selector value: aString [

	BidiData class
		compile: (String streamContents: [ :stream |
					 stream
						 nextPutAll: selector;
						 cr;
						 tab;
						 nextPutAll: '"BidiDataGenerator writes this method."';
						 cr;
						 cr;
						 tab;
						 nextPutAll: '^ ';
						 print: aString ])
		classified: 'generated data'
]

{ #category : 'reading' }
BidiDataGenerator >> defaultFieldsIn: path do: aBlock [
	"Give the block the fields of the lines such as '# @missing: 0590..05FF; Right_To_Left'. They give the value of the code points that no line of data names. A later one says more than an earlier one."

	| prefix |
	prefix := '# @missing: '.
	(self linesOf: path) do: [ :line |
		(line beginsWith: prefix) ifTrue: [ aBlock value: (self fieldsOf: (line allButFirst: prefix size)) ] ]
]

{ #category : 'reading' }
BidiDataGenerator >> fieldsIn: path do: aBlock [
	"Give the block the fields of each line of data."

	(self linesOf: path) do: [ :line | (line copyUpTo: $#) trimBoth ifNotEmpty: [ :data | aBlock value: (self fieldsOf: data) ] ]
]

{ #category : 'reading' }
BidiDataGenerator >> fieldsOf: aString [

	^ (aString splitOn: $;) collect: [ :each | each trimBoth ]
]

{ #category : 'reading' }
BidiDataGenerator >> flag: codePoints with: aFlag [

	codePoints do: [ :each | values at: each + 1 put: ((values at: each + 1) bitOr: aFlag) ]
]

{ #category : 'generating' }
BidiDataGenerator >> generate [
	"Write the data into the image, and have the next question read it."

	self
		compile: #packed value: self packed;
		compile: #unicodeVersion value: self unicodeVersion.
	BidiCharacters reset
]

{ #category : 'reading' }
BidiDataGenerator >> hiddenCodePoints [
	"What is not drawn: what Unicode calls Default_Ignorable_Code_Point, the control and format characters that have no effect on the direction, the direction marks, and what ends a paragraph, a line or a page."

	| hidden |
	hidden := self codePointsWith: 'Default_Ignorable_Code_Point' in: 'DerivedCoreProperties.txt'.
	types withIndexDo: [ :type :index | (type = BN or: [ type = B or: [ type >= LRI ] ]) ifTrue: [ hidden add: index - 1 ] ].
	hidden addAll: #( 16rB 16rC 16r61C 16r200E 16r200F 16r2028 ).
	^ hidden
]

{ #category : 'reading' }
BidiDataGenerator >> linesOf: path [

	^ directory / path readStreamDo: [ :stream | stream contents lines ]
]

{ #category : 'accessing' }
BidiDataGenerator >> packed [
	"The gzip of another version of Pharo may write the same bytes in another way."

	^ (ByteArray streamContents: [ :stream |
			   (GZipWriteStream on: stream)
				   nextPutAll: self bytes;
				   close ]) base64Encoded
]

{ #category : 'reading' }
BidiDataGenerator >> readFlags [

	| openingsAndClosings |
	values := types copy.
	openingsAndClosings := Set new.
	openings := OrderedCollection new.
	self fieldsIn: 'BidiBrackets.txt' do: [ :fields |
			| codePoint |
			codePoint := (self codePointsIn: fields first) first.
			openingsAndClosings add: codePoint.
			fields third = 'o' ifTrue: [ openings add: codePoint ] ].
	openings sort.
	self flag: openingsAndClosings with: BidiCharacters bracketFlag.
	self flag: (self codePointsWith: 'Bidi_Mirrored' in: 'extracted/DerivedBinaryProperties.txt') with: BidiCharacters mirroredFlag.
	self flag: self hiddenCodePoints with: BidiCharacters hiddenFlag
]

{ #category : 'reading' }
BidiDataGenerator >> readMirrors [

	mirrors := OrderedCollection new.
	self
		fieldsIn: 'BidiMirroring.txt'
		do: [ :fields | mirrors add: (self codePointsIn: fields first) first -> (self codePointsIn: fields second) first ].
	mirrors sort: [ :a :b | a key < b key ]
]

{ #category : 'reading' }
BidiDataGenerator >> readTypes [

	| path read |
	types := ByteArray new: 16r110000.
	path := 'extracted/DerivedBidiClass.txt'.
	read := [ :fields |
		        | codePoints |
		        codePoints := self codePointsIn: fields first.
		        types from: codePoints first + 1 to: codePoints last + 1 put: (self typeNamed: fields second) ].
	self
		defaultFieldsIn: path do: read;
		fieldsIn: path do: read
]

{ #category : 'initialization' }
BidiDataGenerator >> setDirectory: aFileReference [

	directory := aFileReference
]

{ #category : 'reading' }
BidiDataGenerator >> typeNamed: aString [
	"The lines of default values write the long names."

	aString = 'Left_To_Right' ifTrue: [ ^ L ].
	aString = 'Right_To_Left' ifTrue: [ ^ R ].
	aString = 'Arabic_Letter' ifTrue: [ ^ AL ].
	aString = 'European_Terminator' ifTrue: [ ^ ET ].
	^ BidiTypes typeNamed: aString
]

{ #category : 'accessing' }
BidiDataGenerator >> unicodeVersion [
	"Answer the version in the first line of a data file, such as '# BidiBrackets-18.0.0.txt'."

	^ ((self linesOf: 'BidiBrackets.txt') first copyAfter: $-) copyUpToLast: $.
]

{ #category : 'writing' }
BidiDataGenerator >> writeInteger: anInteger on: aStream [

	| rest |
	rest := anInteger.
	[ rest > 127 ] whileTrue: [
			aStream nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	aStream nextPut: rest
]

{ #category : 'writing' }
BidiDataGenerator >> writeMirrorsOn: aStream [

	self writeInteger: mirrors size on: aStream.
	mirrors inject: 0 into: [ :previous :each |
			self
				writeInteger: each key - previous on: aStream;
				writeInteger: (each key bitXor: each value) on: aStream.
			each key ]
]

{ #category : 'writing' }
BidiDataGenerator >> writeOpeningsOn: aStream [

	self writeInteger: openings size on: aStream.
	openings inject: 0 into: [ :previous :each |
			self writeInteger: each - previous on: aStream.
			each ]
]

{ #category : 'writing' }
BidiDataGenerator >> writeRunsOn: aStream [
	"All the lengths, then all the values: this compresses better than pairs."

	| ends |
	ends := (1 to: values size) select: [ :index | index = values size or: [ (values at: index) ~= (values at: index + 1) ] ].
	self writeInteger: ends size on: aStream.
	ends inject: 0 into: [ :previous :end |
			self writeInteger: end - previous on: aStream.
			end ].
	ends do: [ :end | self writeInteger: (values at: end) on: aStream ]
]

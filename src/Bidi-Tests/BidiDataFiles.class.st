"
I find the files that the repository keeps in its `data` directory, for the tests.

```smalltalk
BidiDataFiles directory / 'BidiMirroring.txt'
```

I look in the repositories this package was loaded from, on disk or by Iceberg. When the files are elsewhere, say where the directory of the version is:

```smalltalk
BidiDataFiles directory: 'some/path/data/18.0.0' asFileReference
```

I signal an error when I find nothing: a test without its files must not pass.
"
Class {
	#name : 'BidiDataFiles',
	#superclass : 'Object',
	#classInstVars : [
		'directory'
	],
	#category : 'Bidi-Tests-Support',
	#package : 'Bidi-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
BidiDataFiles class >> directory [
	"Answer the directory of the files for the version of `BidiData`."

	^ directory ifNil: [ directory := self findDirectory ]
]

{ #category : 'accessing' }
BidiDataFiles class >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'private' }
BidiDataFiles class >> findDirectory [

	| path |
	path := 'data/' , BidiData unicodeVersion.
	self sourceDirectories do: [ :each |
			{
				each.
				each parent } do: [ :root | (root / path / 'BidiTest.txt') exists ifTrue: [ ^ root / path ] ] ].
	^ self error:
		  ('No repository of this package has the directory {1}. Give it to BidiDataFiles class>>directory:.' format: { path })
]

{ #category : 'accessing' }
BidiDataFiles class >> repositoryDirectory [
	"The directory of the version is in `data`, at the root of the repository."

	^ self directory parent parent
]

{ #category : 'private' }
BidiDataFiles class >> sourceDirectories [
	"Answer the directories this package may have been loaded from: those of its Monticello repositories, then those of Iceberg."

	| repositories |
	repositories := self package mcWorkingCopy repositoryGroup repositories select: [ :each | each isKindOf: MCDirectoryRepository ].
	^ (repositories collect: [ :each | each directory asFileReference ]) , (IceRepository registry
		   select: [ :each | each location isNotNil and: [ each includesPackageNamed: self package name ] ]
		   thenCollect: [ :each | each location asFileReference ])
]

{ #category : 'accessing' }
BidiDataFiles class >> trojanSourceDirectory [

	^ self directory parent / 'trojan-source'
]

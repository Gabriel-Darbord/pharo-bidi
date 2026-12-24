"
I load the packages of Bidi.

- `Core`: the algorithm, lines, places, carets, and marks in a string. It needs only what is in every Pharo image, and adds no method to a class of Pharo;
- `Code`: Core, and the search for misleading text in Pharo code;
- `View`: Core, the view with a caret and a selection, and the panes of the inspector;
- `Wrapping`: Core, and lines cut by the rules of pharo-unicode-segmentation, which it loads;
- `Generator`: Core, and the reader of the files of Unicode that writes the data of Core;
- `Tests`: all of it, and the tests;
- `default`: Core, Code and View.

```smalltalk
Metacello new
	baseline: 'Bidi';
	repository: 'github://Gabriel-Darbord/pharo-bidi:main/src';
	load
```
"
Class {
	#name : 'BaselineOfBidi',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfBidi',
	#package : 'BaselineOfBidi'
}

{ #category : 'baselines' }
BaselineOfBidi >> baseline: spec [

	<baseline>
	spec for: #common do: [
			self unicodeSegmentation: spec.
			spec
				package: 'Bidi' with: [ spec postLoadDoIt: #resetCharacters ];
				package: 'Bidi-Code' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-View' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-Wrapping' with: [ spec requires: #( 'Bidi' 'UnicodeSegmentation' ) ];
				package: 'Bidi-Generator' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-Tests' with: [ spec requires: #( 'Bidi-Generator' 'Bidi-Code' 'Bidi-View' ) ];
				package: 'Bidi-Wrapping-Tests' with: [ spec requires: #( 'Bidi-Wrapping' 'Bidi-View' ) ].
			spec
				group: 'Core' with: #( 'Bidi' );
				group: 'Code' with: #( 'Bidi-Code' );
				group: 'View' with: #( 'Bidi-View' );
				group: 'Wrapping' with: #( 'Bidi-Wrapping' );
				group: 'Generator' with: #( 'Bidi-Generator' );
				group: 'Tests' with: #( 'Bidi-Tests' 'Bidi-Wrapping-Tests' );
				group: 'default' with: #( 'Core' 'Code' 'View' ) ]
]

{ #category : 'actions' }
BaselineOfBidi >> resetCharacters [
	"An image that has used an older version keeps the tables made from its data. Metacello sends this after it loads the package Bidi."

	self class environment at: #BidiCharacters ifPresent: [ :charactersClass | charactersClass reset ]
]

{ #category : 'baselines' }
BaselineOfBidi >> unicodeSegmentation: spec [
	"Pinned to a commit: the project has no release yet."

	spec baseline: 'UnicodeSegmentation' with: [
			spec
				repository: 'github://Gabriel-Darbord/pharo-unicode-segmentation:9e29f8b7b2b182356243558465b5ebc6c4a94f69/src';
				loads: #( 'Core' ) ]
]

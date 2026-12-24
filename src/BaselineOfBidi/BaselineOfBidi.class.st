"
I load the packages of Bidi.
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
			spec
				package: 'Bidi' with: [ spec postLoadDoIt: #resetCharacters ];
				package: 'Bidi-Code' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-View' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-Generator' with: [ spec requires: #( 'Bidi' ) ];
				package: 'Bidi-Tests' with: [ spec requires: #( 'Bidi-Generator' 'Bidi-Code' 'Bidi-View' ) ].
			spec
				group: 'Core' with: #( 'Bidi' );
				group: 'Code' with: #( 'Bidi-Code' );
				group: 'View' with: #( 'Bidi-View' );
				group: 'Generator' with: #( 'Bidi-Generator' );
				group: 'Tests' with: #( 'Bidi-Tests' );
				group: 'default' with: #( 'Core' 'Code' 'View' ) ]
]

{ #category : 'actions' }
BaselineOfBidi >> resetCharacters [
	"An image that has used an older version keeps the tables made from its data. Metacello sends this after it loads the package Bidi."

	self class environment at: #BidiCharacters ifPresent: [ :charactersClass | charactersClass reset ]
]

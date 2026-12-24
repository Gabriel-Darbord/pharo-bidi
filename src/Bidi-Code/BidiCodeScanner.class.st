"
I cut Pharo code into lines, and each line into `BidiCodeAtom`s.

I know only where comments, strings, characters and names begin and end. That is all that the check of the order needs, and it works with code that does not compile. A line ends where a paragraph ends for rule P1 of UAX #9, also inside a comment or a string.
"
Class {
	#name : 'BidiCodeScanner',
	#superclass : 'Object',
	#instVars : [
		'source',
		'position',
		'atoms'
	],
	#category : 'Bidi-Code-Model',
	#package : 'Bidi-Code',
	#tag : 'Model'
}

{ #category : 'instance creation' }
BidiCodeScanner class >> on: aString [

	^ self new setSource: aString
]

{ #category : 'private' }
BidiCodeScanner >> add: kind to: stop [
	"Add an atom that begins here, and go to the character after it."

	stop >= position ifTrue: [ atoms addLast: (BidiCodeAtom kind: kind from: position to: stop) ].
	position := stop + 1
]

{ #category : 'scanning' }
BidiCodeScanner >> atoms [
	"Answer the atoms in the order of the source."

	atoms := OrderedCollection new.
	position := 1.
	[ position <= source size ] whileTrue: [ self scanAtom ].
	^ atoms asArray
]

{ #category : 'private' }
BidiCodeScanner >> endOfTextWith: quote [
	"Answer the place of the quote that ends the text, or the place after the source when there is none."

	| index |
	index := position.
	[ index <= source size ] whileTrue: [
			(source at: index) = quote
				ifFalse: [ index := index + 1 ]
				ifTrue: [
						(source at: index + 1 ifAbsent: [ nil ]) = quote ifFalse: [ ^ index ].
						index := index + 2 ] ].
	^ source size + 1
]

{ #category : 'private' }
BidiCodeScanner >> isColonOfKeywordAt: index [
	"The colon of an assignment is no part of the name."

	^ (source at: index ifAbsent: [ nil ]) = $: and: [ (source at: index + 1 ifAbsent: [ nil ]) ~= $= ]
]

{ #category : 'private' }
BidiCodeScanner >> isPointOfNumberAt: index [
	"A point is a part of a number when a digit comes after it."

	^ (source at: index) = $. and: [ index < source size and: [ (source at: index + 1) isDigit ] ]
]

{ #category : 'private' }
BidiCodeScanner >> isWordCharacter: aCharacter [

	^ aCharacter isAlphaNumeric or: [ aCharacter = $_ ]
]

{ #category : 'private' }
BidiCodeScanner >> scanAtom [

	| character |
	character := source at: position.
	character isSeparator ifTrue: [ ^ position := position + 1 ].
	character = $" ifTrue: [ ^ self scanTextOfKind: #comment ].
	character = $' ifTrue: [ ^ self scanTextOfKind: #string ].
	character = $$ ifTrue: [ ^ self add: #sign to: (position + 1 min: source size) ].
	(self isWordCharacter: character) ifTrue: [ ^ self scanWord ].
	self add: #sign to: position
]

{ #category : 'private' }
BidiCodeScanner >> scanLineOfKind: kind to: end [
	"Add the text up to the end of the line or up to `end`, without the characters that end the line."

	| characters stop |
	characters := BidiCharacters current.
	stop := position.
	[ stop <= end and: [ (characters isParagraphSeparator: (source at: stop)) not ] ] whileTrue: [ stop := stop + 1 ].
	self add: kind to: stop - 1.
	[ position <= end and: [ characters isParagraphSeparator: (source at: position) ] ] whileTrue: [ position := position + 1 ]
]

{ #category : 'private' }
BidiCodeScanner >> scanTextOfKind: kind [
	"The quotes are atoms, and so is the text between them on each line. A quote that is written twice is a part of the text."

	| quote end |
	quote := source at: position.
	self add: #sign to: position.
	end := self endOfTextWith: quote.
	[ position < end ] whileTrue: [ self scanLineOfKind: kind to: end - 1 ].
	end <= source size ifTrue: [ self add: #sign to: end ]
]

{ #category : 'private' }
BidiCodeScanner >> scanWord [
	"A name, a keyword with its colon, or a number."

	| stop isNumber |
	isNumber := (source at: position) isDigit.
	stop := position.
	[
		stop < source size and: [
			(self isWordCharacter: (source at: stop + 1)) or: [ isNumber and: [ self isPointOfNumberAt: stop + 1 ] ] ] ] whileTrue: [
		stop := stop + 1 ].
	(self isColonOfKeywordAt: stop + 1) ifTrue: [ stop := stop + 1 ].
	self add: #word to: stop
]

{ #category : 'initialization' }
BidiCodeScanner >> setSource: aString [

	source := aString
]

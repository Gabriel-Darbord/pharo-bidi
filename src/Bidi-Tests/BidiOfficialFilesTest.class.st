"
I run the two test files that Unicode publishes for UAX #9. Every case is run and none is skipped: each test asserts how many cases the file has.

`BidiTest.txt` has types of characters. Each line says for which directions of the paragraph it holds: found from the first letter, from left to right, from right to left. I make a string with one character for each type, and run it once for each of these directions.

`BidiCharacterTest.txt` has characters, with the level that the paragraph must have.

Both files give the levels after the rules for lines, with the whole paragraph on one line, and the order of the characters. They have an `x` for the characters that rule X9 removes, which have no level in the text of the rules. This library gives them one, so I leave them out of the comparison.
"
Class {
	#name : 'BidiOfficialFilesTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Conformance',
	#package : 'Bidi-Tests',
	#tag : 'Conformance'
}

{ #category : 'running' }
BidiOfficialFilesTest >> check: aString level: aLevelOrNil levels: levels order: order description: aText [
	"The order is the one of the file, which counts from 0. Answer the paragraph."

	| paragraph line |
	paragraph := BidiParagraph on: aString level: aLevelOrNil.
	line := paragraph line.
	self
		assert: aText -> (line levels asArray with: levels collect: [ :level :expected | expected ifNotNil: [ level ] ])
		equals: aText -> levels.
	self
		assert: aText -> (line visualOrder select: [ :index | (levels at: index) isNotNil ] thenCollect: [ :index | index - 1 ])
		equals: aText -> order.
	^ paragraph
]

{ #category : 'running' }
BidiOfficialFilesTest >> defaultTimeLimit [

	^ 30 minutes
]

{ #category : 'running' }
BidiOfficialFilesTest >> levelsIn: aString [
	"Answer the levels as numbers, and nil for an x."

	^ aString substrings collect: [ :each | each = 'x' ifFalse: [ each asInteger ] ]
]

{ #category : 'running' }
BidiOfficialFilesTest >> linesOf: aFileName do: aBlock [
	"Evaluate the block with each line that is not empty and not a comment."

	(BidiDataFiles directory / aFileName) contents linesDo: [ :line |
		(line isEmpty or: [ line first = $# ]) ifFalse: [ aBlock value: line ] ]
]

{ #category : 'accessing' }
BidiOfficialFilesTest >> sampleOfType: aName [
	"Answer one character of this type. None is a bracket, because the file knows nothing of them."

	^ (Dictionary newFromPairs:
		   #( L 16r61 R 16r5D0 AL 16r627 EN 16r31 AN 16r661 ES 16r2B ET 16r24 CS 16r2C NSM 16r300 BN 16rAD B 16r2029 S 16r9 WS 16r20
		      ON 16r21 LRI 16r2066 RLI 16r2067 FSI 16r2068 PDI 16r2069 LRE 16r202A RLE 16r202B LRO 16r202D RLO 16r202E PDF 16r202C ))
		  at: aName asSymbol
]

{ #category : 'tests' }
BidiOfficialFilesTest >> testCharacters [
	"BidiCharacterTest.txt. The fields are: the characters, the direction asked for, the level of the paragraph, the levels, the order."

	| count |
	count := 0.
	self linesOf: 'BidiCharacterTest.txt' do: [ :line |
			| fields string paragraph |
			fields := line splitOn: $;.
			string := fields first substrings collect: [ :each | (Integer readFrom: each base: 16) asCharacter ] as: String.
			count := count + 1.
			paragraph := self
				             check: string
				             level: (#( 0 1 nil ) at: fields second asInteger + 1)
				             levels: (self levelsIn: fields fourth)
				             order: (self levelsIn: (fields at: 5))
				             description: line.
			self assert: line -> paragraph level equals: line -> fields third asInteger ].
	self assert: count equals: 91707
]

{ #category : 'tests' }
BidiOfficialFilesTest >> testTypes [
	"BidiTest.txt. The bits after the semicolon say for which directions of the paragraph the line holds."

	| levels order lines paragraphs samples |
	lines := paragraphs := 0.
	samples := Dictionary new.
	self linesOf: 'BidiTest.txt' do: [ :line |
			(line beginsWith: '@Levels:') ifTrue: [ levels := self levelsIn: (line allButFirst: 8) ].
			(line beginsWith: '@Reorder:') ifTrue: [ order := self levelsIn: (line allButFirst: 9) ].
			line first = $@ ifFalse: [
					| fields string bits |
					fields := line splitOn: $;.
					string := fields first substrings
						          collect: [ :each | samples at: each ifAbsentPut: [ (self sampleOfType: each) asCharacter ] ]
						          as: String.
					bits := fields second trimBoth asInteger.
					lines := lines + 1.
					#( 1 nil 2 0 4 1 ) pairsDo: [ :bit :level |
							(bits anyMask: bit) ifTrue: [
									paragraphs := paragraphs + 1.
									self
										check: string
										level: level
										levels: levels
										order: order
										description: line ] ] ] ].
	self assert: lines equals: 490846.
	self assert: paragraphs equals: 770241
]

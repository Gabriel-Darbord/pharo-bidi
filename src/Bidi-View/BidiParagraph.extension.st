Extension { #name : 'BidiParagraph' }

{ #category : '*Bidi-View' }
BidiParagraph >> inspectionLevels: aBuilder [
	"Show the level of each character, with the rule that gave it."

	<inspectorPresentationOrder: 2 title: 'Levels'>
	^ self line inspectionLevels: aBuilder
]

{ #category : '*Bidi-View' }
BidiParagraph >> inspectionView: aBuilder [
	"Show the paragraph, with a caret and a selection. Its line feed would make one more line."

	<inspectorPresentationOrder: 1 title: 'Text'>
	^ (BidiText on: (string copyFrom: start to: self endOfText) level: level) inspectionView: aBuilder
]

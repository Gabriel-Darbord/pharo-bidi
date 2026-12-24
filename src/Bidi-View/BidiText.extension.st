Extension { #name : 'BidiText' }

{ #category : '*Bidi-View' }
BidiText >> inspectionView: aBuilder [
	"Show the text, with a caret and a selection."

	<inspectorPresentationOrder: 1 title: 'Text'>
	^ aBuilder newMorph
		  morph: ((BidiMorph onText: self)
				   hResizing: #spaceFill;
				   vResizing: #spaceFill;
				   yourself);
		  yourself
]

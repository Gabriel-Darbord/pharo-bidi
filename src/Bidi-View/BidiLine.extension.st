Extension { #name : 'BidiLine' }

{ #category : '*Bidi-View' }
BidiLine >> inspectionLevels: aBuilder [
	"Show the level of each character, with the rule that gave it."

	<inspectorPresentationOrder: 1 title: 'Levels'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: ((SpStringTableColumn title: 'Place' evaluated: [ :trace | trace index printString ])
				   width: 50;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'On the line' evaluated: [ :trace | trace visualIndex printString ])
				   width: 80;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Character' evaluated: [ :trace | trace label ])
				   width: 80;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Code point' evaluated: [ :trace | trace codePointString ])
				   width: 80;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Type' evaluated: [ :trace | trace typeName ])
				   width: 50;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Level' evaluated: [ :trace | trace level printString ])
				   width: 50;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Rule' evaluated: [ :trace | trace levelRule ])
				   width: 50;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'What each rule changed' evaluated: [ :trace | trace stepsString ]);
		  items: (BidiTrace allForLine: self);
		  yourself
]

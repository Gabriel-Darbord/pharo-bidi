"
I compare this library with ICU and with python-bidi, on random paragraphs. `scripts/compare/generate.py` writes the file with their answers. I read it from the place that the environment variable BIDI_CASES names, and I am skipped when there is none.

`BidiComparison` knows the differences that have an explanation. The page `docs/testing.md` tells them. Any other difference is a failure.
"
Class {
	#name : 'BidiComparisonTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Comparison',
	#package : 'Bidi-Tests',
	#tag : 'Comparison'
}

{ #category : 'accessing' }
BidiComparisonTest >> cases [

	| name |
	name := OSEnvironment current at: 'BIDI_CASES' ifAbsent: [ ^ self skip: 'BIDI_CASES names no file' ].
	^ BidiComparison readFrom: name asFileReference
]

{ #category : 'accessing' }
BidiComparisonTest >> defaultTimeLimit [

	^ 20 minutes
]

{ #category : 'tests' }
BidiComparisonTest >> testSameAsOthers [
	"All in one test, so that the file is read once. The numbers go to the output, for the log of the run."

	| cases fromICU fromPythonBidi |
	cases := self cases.
	self denyEmpty: cases.
	fromICU := cases reject: [ :each | each agreesWithICU ].
	fromPythonBidi := cases select: [ :each | each hasAnswerOfPythonBidi and: [ each agreesWithPythonBidi not ] ].
	self crTrace: ('{1} paragraphs. {2} differ from ICU, and {3} from python-bidi.' format: {
				 cases size.
				 fromICU size.
				 fromPythonBidi size }).
	self assertEmpty: (fromICU reject: [ :each | each isKnownDifferenceFromICU ] thenCollect: [ :each | each description ]).
	self assertEmpty:
		(fromPythonBidi reject: [ :each | each isKnownDifferenceFromPythonBidi ] thenCollect: [ :each | each description ])
]

Class {
	#name : 'BidiParagraphTest',
	#superclass : 'TestCase',
	#category : 'Bidi-Tests-Tests',
	#package : 'Bidi-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
BidiParagraphTest >> hebrew [
	"Three letters."

	^ 'אבג'
]

{ #category : 'accessing' }
BidiParagraphTest >> mark: codePoint [

	^ String with: codePoint asCharacter
]

{ #category : 'tests' }
BidiParagraphTest >> testDeepestLevel [
	"Level 125 is the deepest, rule X1. Isolates that are deeper have no effect, but their ends are counted."

	| paragraph |
	paragraph := BidiParagraph on:
		             (String new: 200 withAll: 16r2067 asCharacter) , 'a' , (String new: 200 withAll: 16r2069 asCharacter) , 'b'.
	self assert: paragraph levels max equals: 126.
	self assert: (paragraph levelAt: 201) equals: 126.
	self assert: (paragraph levelAt: 402) equals: 0
]

{ #category : 'tests' }
BidiParagraphTest >> testDefaultLevel [

	self assert: (BidiParagraph on: '123' defaultLevel: 1) level equals: 1.
	self assert: (BidiParagraph on: 'a' defaultLevel: 1) level equals: 0.
	self assert: (BidiParagraph on: self hebrew defaultLevel: 0) level equals: 1.
	self assert: (BidiParagraph on: '' defaultLevel: 1) level equals: 1
]

{ #category : 'tests' }
BidiParagraphTest >> testFirstLetterTellsTheDirection [

	self assert: (BidiParagraph on: '1. ' , self hebrew) level equals: 1.
	self assert: (BidiParagraph on: 'a ' , self hebrew) level equals: 0.
	self assert: (BidiParagraph on: BidiSamples arabicArticle) isRightToLeft.
	self assert: (BidiParagraph on: '') level equals: 0.
	self assert: (BidiParagraph on: '123') level equals: 0
]

{ #category : 'tests' }
BidiParagraphTest >> testIsolatesWithoutADirectionInDeepIsolates [
	"Rule X5c looks for the first letter inside each FSI. A letter in an inner isolate counts for that one only."

	| fsi pdi paragraph |
	fsi := self mark: 16r2068.
	pdi := self mark: 16r2069.
	paragraph := BidiParagraph leftToRightOn: fsi , fsi , 'a' , pdi , self hebrew , pdi.
	self assert: paragraph levels asArray equals: #( 0 1 2 1 1 1 1 0 )
]

{ #category : 'tests' }
BidiParagraphTest >> testLettersInAnIsolateDoNotTellTheDirection [

	self assert: (BidiParagraph on: (self mark: 16r2068) , 'a' , (self mark: 16r2069) , self hebrew) level equals: 1.
	self assert: (BidiParagraph on: (self mark: 16r2068) , 'a' , self hebrew) level equals: 0
]

{ #category : 'tests' }
BidiParagraphTest >> testMoreThanOneParagraph [

	self
		should: [ BidiParagraph on: 'a' , String cr , 'b' ]
		raise: Error
		whoseDescriptionIncludes: 'more than one paragraph'
		description: 'the string must be cut first'.
	self assert: (BidiParagraph on: 'a' , String crlf) size equals: 3
]

{ #category : 'tests' }
BidiParagraphTest >> testOtherLevelsAreRefused [

	self
		should: [ BidiParagraph on: 'a' level: 2 ]
		raise: Error
		whoseDescriptionIncludes: '0 or 1'
		description: 'a paragraph has level 0 or 1'
]

{ #category : 'tests' }
BidiParagraphTest >> testPlainText [
	"Text without a letter from right to left or a mark gets no list of levels before somebody asks."

	#( 'Hello' '' '1 + 2 = 3' 'œuvre — naïve' '日本語 “quoted”' ) do: [ :each |
			self assert: (BidiParagraph on: each) isPlain.
			self assert: (BidiParagraph on: each) levels equals: (ByteArray new: each size) ].
	self deny: (BidiParagraph on: 'a' , self hebrew) isPlain.
	self deny: (BidiParagraph on: 'a ١') isPlain.
	self deny: (BidiParagraph on: 'a' , (self mark: 16r202E) , 'b') isPlain.
	self deny: (BidiParagraph rightToLeftOn: 'Hello') isPlain
]

{ #category : 'tests' }
BidiParagraphTest >> testPlainTextHasTheLevelsOfTheRules [
	"The short way must answer what the rules answer."

	| strings |
	strings := {
		           'Hello (1), 3.5%'.
		           ('a' , (self mark: 16rAD) , '1').
		           ('a' , (self mark: 16r2069) , '1' , (self mark: 16r202C)).
		           ((self mark: 16r200E) , '— 1').
		           ('1' , (self mark: 16r2029)) }.
	strings do: [ :each |
			self assert: (BidiParagraph on: each) isPlain.
			self
				assert: ((BidiResolver on: each level: nil)
						 resolve;
						 levels)
				equals: (ByteArray new: each size) ]
]

{ #category : 'tests' }
BidiParagraphTest >> testStringIsNotChanged [

	| string |
	string := BidiSamples titleInArabicIsolated.
	self assert: (BidiParagraph on: string) string identicalTo: string.
	(BidiParagraph on: string) line visualString.
	self assert: string equals: BidiSamples titleInArabicIsolated
]

{ #category : 'tests' }
BidiParagraphTest >> testTimeGrowsWithTheLength [
	"Four times the text must not take sixteen times as long. The texts have the deepest nesting, brackets that nobody closes, and isolates that nobody ends. The bound is wide, because other work on the machine makes times uncertain."

	self timeLimit: 2 minutes.
	{
		((String new: 124 withAll: 16r2067 asCharacter) , 'a(' , (String new: 124 withAll: 16r2069 asCharacter)).
		((String new: 60 withAll: $() , self hebrew).
		((self mark: 16r2068) , '[').
		(self hebrew , '(a) 12 ') } do: [ :unit |
			| time |
			time := [ :size |
				        | text |
				        text := String
					                new: size
					                streamContents: [ :stream | [ stream position < size ] whileTrue: [ stream nextPutAll: unit ] ].
				        Smalltalk garbageCollect.
				        (1 to: 3)
					        inject: SmallInteger maxVal
					        into: [ :least :each | least min: [ (BidiParagraph on: text) line visualString ] timeToRun asMicroseconds ] ].
			self assert: (time value: 100000) < (10 * (time value: 25000)) ]
]

{ #category : 'tests' }
BidiParagraphTest >> testTooManyOpenBrackets [
	"BD16 has room for 63 open brackets. With one more there is no pair at all. Then each bracket is a neutral, and the last one takes the direction of the text around it."

	| levelOfLastBracket |
	levelOfLastBracket := [ :count |
		                      | text |
		                      text := 'a' , (String new: count withAll: $() , self hebrew , (String new: count withAll: $)) , '1'.
		                      (BidiParagraph leftToRightOn: text) levelAt: text size - 1 ].
	self assert: (levelOfLastBracket value: 63) equals: 0.
	self assert: (levelOfLastBracket value: 64) equals: 1
]

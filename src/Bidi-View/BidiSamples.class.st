"
I have short texts in Arabic and in Hebrew, for the examples and the tests. Each comes from a public source, so that it means something to those who read these languages.

- The World Wide Web Consortium, ""Inline markup and bidirectional text in HTML"", https://www.w3.org/International/articles/inline-bidi-markup/, and ""How to use Unicode controls for bidi text"", https://www.w3.org/International/questions/qa-bidi-unicode-controls
- The Universal Declaration of Human Rights, in the plain text of the project ""UDHR in XML"", https://efele.net/udhr

```smalltalk
(BidiParagraph on: BidiSamples titleInArabic) line runs size. ""5""
(BidiParagraph on: BidiSamples hebrewArticle) isRightToLeft. ""true""
```

My methods write direction marks as code points, because in the source they would be invisible.
"
Class {
	#name : 'BidiSamples',
	#superclass : 'Object',
	#category : 'Bidi-View-Examples',
	#package : 'Bidi-View',
	#tag : 'Examples'
}

{ #category : 'accessing' }
BidiSamples class >> all [
	"Answer the name of each sample with its text."

	^ #( titleInArabic titleInArabicIsolated hebrewWithEnglish hebrewArticle arabicArticle arabicWithNumbers ) collect: [ :each |
		  each -> (self perform: each) ]
]

{ #category : 'samples' }
BidiSamples class >> arabicArticle [
	"The first article of the Universal Declaration of Human Rights in Arabic."

	^ 'يولد جميع الناس أحرارًا متساوين في الكرامة والحقوق. وقد وهبوا عقلاً وضميرًا وعليهم أن يعامل بعضهم بعضًا بروح الإخاء.'
]

{ #category : 'samples' }
BidiSamples class >> arabicWithNumbers [
	"From the head of the Universal Declaration of Human Rights in Arabic: the number of the resolution and its date."

	^ 'اعتُمد بموجب قرار الجمعية العامة 217 ألف (د-3) المؤرخ في 10 كانون الأول / ديسمبر 1948.'
]

{ #category : 'samples' }
BidiSamples class >> hebrewArticle [
	"The first article of the Universal Declaration of Human Rights in Hebrew."

	^ 'כל בני אדם נולדו בני חורין ושווים בערכם ובזכויותיהם. כולם חוננו בתבונה ובמצפון, לפיכך חובה עליהם לנהוג איש ברעהו ברוח של אחוה.'
]

{ #category : 'samples' }
BidiSamples class >> hebrewWithEnglish [
	"From the W3C. A Hebrew sentence that begins and ends with English words, so only a program that is told so shows it from right to left."

	^ 'W3C (World Wide Web Consortium) מעביר את שירותי הארחה באירופה ל - ERCIM.'
]

{ #category : 'samples' }
BidiSamples class >> titleInArabic [
	"From the W3C. An Arabic title that ends with C++, in an English sentence. Without marks, C++ is shown at the right of the Arabic words. A reader of Arabic expects the end of the title at their left."

	^ 'The title is مدخل إلى C++ in Arabic.'
]

{ #category : 'samples' }
BidiSamples class >> titleInArabicIsolated [
	"From the W3C. The same sentence with the title in an isolate from right to left, and C++ in one from left to right."

	^ 'The title is {1}مدخل إلى {2}C++{3}{3} in Arabic.' format: {
			  16r2067 asCharacter.
			  16r2066 asCharacter.
			  16r2069 asCharacter }
]

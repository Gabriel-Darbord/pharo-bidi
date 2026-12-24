"
I hold what the Unicode Character Database says of the characters for the Unicode Bidirectional Algorithm, packed in one string: compressed with gzip, then in base64.

`BidiDataGenerator`, in the package Bidi-Generator, writes my methods `packed` and `unicodeVersion` from the files in the `data` directory of the repository. The Unicode License V3 covers this data: see `data/LICENSE.txt`.

I am read once, by `BidiCharacters`, which answers the questions about a character.

```smalltalk
BidiData unicodeVersion. ""'18.0.0'""
```

Unpacked, I am a sequence of integers. Each integer takes seven bits of each byte, the lowest first, and the high bit says that another byte follows.

- The number of runs, then for each run its length. A run is a sequence of code points with the same type and the same flags. The runs cover all the code points.
- For each run, its value: the type, as `BidiTypes` numbers it, plus the flags of `BidiCharacters`.
- The number of characters that have a mirrored character, then each one: its distance from the one before, and the mirrored character, exclusive or itself.
- The number of opening brackets, then each one, as its distance from the one before.
"
Class {
	#name : 'BidiData',
	#superclass : 'Object',
	#category : 'Bidi-Data',
	#package : 'Bidi',
	#tag : 'Data'
}

{ #category : 'generated data' }
BidiData class >> packed [
	"BidiDataGenerator writes this method."

	^ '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'
]

{ #category : 'reading' }
BidiData class >> readIntegerFrom: aStream [
	"Seven bits in each byte, the lowest first. The high bit says that more follow."

	| value shift byte |
	value := 0.
	shift := 0.
	[
		byte := aStream next.
		value := value + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte > 127 ] whileTrue.
	^ value
]

{ #category : 'reading' }
BidiData class >> readIntegersFrom: aStream [
	"Read how many integers there are, then the integers."

	^ (1 to: (self readIntegerFrom: aStream)) collect: [ :each | self readIntegerFrom: aStream ]
]

{ #category : 'generated data' }
BidiData class >> unicodeVersion [
	"BidiDataGenerator writes this method."

	^ '18.0.0'
]

{ #category : 'accessing' }
BidiData class >> unpackedBytes [

	^ (GZipReadStream on: self packed base64Decoded) upToEnd asByteArray
]

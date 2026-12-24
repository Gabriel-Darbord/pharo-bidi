# Unicode data

## Files

`data/<version>/` holds the files of the Unicode Character Database that this
project reads, unchanged, at the paths they have under
`https://www.unicode.org/Public/<version>/ucd/`. All are under the Unicode
License V3, in `data/LICENSE.txt`.

| What | File |
|---|---|
| Type of a character, Bidi_Class | `extracted/DerivedBidiClass.txt` |
| Pairs of brackets | `BidiBrackets.txt` |
| Mirrored characters | `BidiMirroring.txt`, `extracted/DerivedBinaryProperties.txt` |
| Characters that are not drawn, Default_Ignorable_Code_Point | `DerivedCoreProperties.txt` |
| Tests | `BidiTest.txt`, `BidiCharacterTest.txt` |

## Size

An image needs none of these files. The generator writes what the algorithm needs
into the method `BidiData class>>packed`, as one string of about 2,400
characters: runs of code points with their type, compressed with gzip, in base64.
At its first use, `BidiCharacters` makes two tables from it, of about 65 KB
together. They answer the type of a character in one step. This takes some
milliseconds.

`BidiCharacters reset` forgets the tables. They come back when somebody asks.

## The generator

It is in the group `Generator`. This writes the method again:

```smalltalk
(BidiDataGenerator on: 'data/18.0.0' asFileReference) generate
```

A test reads the files again and compares each code point with what the image
answers.

## Moving to another version of Unicode

1. Download the files: `scripts/fetch-unicode-data.sh <version>`.
2. Run the generator on the new directory. It writes the version too.
3. Read the section "Modifications" of UAX #9. When a rule changed, change the
   method with its name, in `BidiResolver`, `BidiIsolatingRunSequence`,
   `BidiLine` or `BidiRun`.
4. Change the numbers of cases in `BidiOfficialFilesTest`, and run the tests.
5. Remove the directory of the old version, and change the version in the README
   and in these pages.

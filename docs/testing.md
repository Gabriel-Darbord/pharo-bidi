# Tests

Load the group `Tests` and run the packages `Bidi-Tests` and
`Bidi-Wrapping-Tests`:

```smalltalk
Metacello new
	baseline: 'Bidi';
	repository: 'tonel://path/to/pharo-bidi/src';
	load: 'Tests'
```

The tests read `data/` and the pages of `docs/` from the repository that the
package was loaded from. When it is somewhere else, say where:

```smalltalk
BidiDataFiles directory: 'path/to/pharo-bidi/data/18.0.0' asFileReference
```

## Official files

`BidiOfficialFilesTest` runs the two test files of Unicode, all of them. It checks
the number of cases, so a file that is cut short fails.

- `BidiTest.txt` has 490,846 lines with types instead of characters. Each line
  names one to three directions of the paragraph, which makes 770,241 paragraphs.
- `BidiCharacterTest.txt` has 91,707 paragraphs with characters, levels and order.

## Random lines

`BidiRandomLinesTest` makes paragraphs from characters of every type and cuts them
at random. It checks what must be true of any line:

- each place in the string goes to one place on the line, and back;
- a selection covers its characters and no others;
- the keys left and right go over the line and back.

## ICU and python-bidi

The official files do not have every combination. So we compared 100,000 random
paragraphs, with brackets, marks and one to several lines, with two other
programs:

- ICU 72.1, which comes with Windows, for each line of each paragraph;
- [python-bidi](https://pypi.org/project/python-bidi/) 0.6.12, for each paragraph
  as one line.

The characters are those that ICU knows and to which it gives the same type as
Unicode 18.0.0. Characters that rule X9 removes are left out, because the standard
gives them no place. For a line with only one direction, ICU answers no levels, so
there only the order is compared. python-bidi is not asked about a paragraph
with a character that is too new for it.

78 answers differ. We then compared 400,000 other paragraphs, and found two more
causes. Each difference was explained, and the tests accept only these causes:

| Program | Differs in the first 100,000 | Cause |
|---|--:|---|
| ICU | 10 | A nonspacing mark after a bracket. Rule N0 gives it the direction of the bracket. ICU does not for each of them. |
| ICU | 2 | An isolate mark with no partner inside an override. Rule X6a gives it the direction of the override. ICU keeps it neutral. |
| ICU | 0 | A bracket inside an override. The override makes it a letter, so by definitions BD14 and BD15 it has no partner. ICU makes a pair with it. |
| python-bidi | 66 | A paragraph from right to left where only rule L1 makes a level odd. python-bidi does not reorder such a line at all. |
| python-bidi | 0 | A pair of brackets after an isolate. Rule N0 can give it the direction of the last letter before it. When that letter is before the isolate, python-bidi takes the first letter there, and not the last. |

To repeat it, with other random paragraphs if you want (`--seed`):

```sh
pip install python-bidi==0.6.12
python scripts/compare/generate.py 100000 > cases.txt
```

Then run `BidiComparisonTest` in an image that was started with the environment
variable `BIDI_CASES`, the path of this file. Without the variable the test is
skipped. The optional workflow of the repository does it for each change, with
the ICU of its system. That ICU can know more characters, so the paragraphs and
the number of differences are not the same there.

## A browser

The same texts in `BidiMorph` and in Microsoft Edge, with the same font and the
same width:

![Six texts in Pharo and in a browser](images/comparison.png)

A script in the page asked the browser for the place of each character. On each
line, the order is the one of this library. The marks that sit on a letter are
left out: the browser gives them a part of the width of the letter. The Arabic
letters do not join in Pharo, so a line can be wider and be cut elsewhere: see
[Drawing](drawing.md). For the comparison, the library cut the lines where the
browser did.

## Trojan Source

`data/trojan-source/` has the examples of
[the repository of the paper](https://github.com/nickboucher/trojan-source), at
the commit in its `SOURCE.txt`. `BidiMarkFinderTest` finds the marks in all of
them, except those with letters that look like others, which have no mark.
`BidiCodeTest` checks the methods and the class comments of the whole image, and
expects no problem.

## Examples

`BidiExamplesTest` runs the examples of the class comments, of the README and of
these pages.

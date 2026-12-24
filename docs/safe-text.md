# Safe text

A program shows a text in one order, and a compiler reads it in another. With
invisible marks, somebody can write code that looks harmless in a review and
does something else. The paper ["Trojan Source"](https://trojansource.codes/)
describes such attacks. [UTS #55](https://www.unicode.org/reports/tr55/) says
what tools should do.

This library finds the marks and shows them. It does not remove them: Arabic and
Hebrew texts need some of them.

## In a string

```smalltalk
| finder |
finder := BidiMarkFinder on: 'user ' , 16r202E asCharacter asString , 'nimda'.
finder hasMarks. "true"
finder marks first name. "#RLO"
finder marks first index. "6"
finder unterminatedMarks size. "1"
finder visibleString. "'user «RLO»nimda'"
```

Three questions, from the widest to the narrowest:

- `marks`: all invisible characters. A ZERO WIDTH SPACE changes no order, but it
  makes two names different that look the same.
- `directionMarks`: those that change the order.
- `unterminatedMarks`: those that change the order and have no end. They act on
  all the text after them, up to the end of the paragraph. In an ordinary text
  this is nearly always a mistake or an attack.

`visibleString` is for a tool that draws the characters one after the other.
Where marks have an effect, a name between `«` and `»` changes the order of its
neighbours. So the view draws the names above the text instead, and keeps the
order: `BidiMorph>>showsMarks:`.

## In Pharo code

`BidiCode`, in the package `Bidi-Code`, knows what a comment and a string are.
So it can say when the code looks different from what it is:

```smalltalk
| mark code |
mark := 16r202E asCharacter asString.
code := BidiCode on: 'open "' , mark , ' ." ^ false'.
code problems size. "1"
code problems first description. "'RLO changes the order of the text after its comment'"
code problems first visibleLine includesSubstring: '«RLO»'. "true"
```

It reports three things.

1. **A mark acts outside its comment or its string.** This is the attack of
   "Trojan Source". Section 5.1.6 of UTS #55 asks for this warning.
2. **An invisible character is outside comments and strings.** Pharo refuses
   most of them, but a file or a review can have them. It accepts those that are
   letters, such as HANGUL FILLER (U+3164): a variable can then have a name that
   nobody sees.
3. **The parts of a line are shown in another order.** This happens without any
   mark. In an array of two Hebrew strings, the second string is shown first.
   The code is honest, but a reader can be wrong about it.

A mark whose effect ends inside its string is no problem: a translated message
may need it.

To check a class, a package or the whole image:

```smalltalk
BidiCode problemsInClass: BidiParagraph. "#()"
BidiCode problemsInPackage: BidiParagraph package.
BidiCode problemsInSystem
```

`BidiCodeRule` shows the same problems among the critiques of the Pharo tools.

UTS #55 also proposes to put invisible marks between the words of code, so that
it is shown in the right order. This is not possible in Pharo: its compiler
accepts no direction mark outside comments and strings.

## What is not found

- Letters that look like other letters, such as the Cyrillic and the Latin `a`.
  This needs other data of Unicode, that of
  [UTS #39](https://www.unicode.org/reports/tr39/). Among the examples of
  "Trojan Source", those named `homoglyph-function` are of this kind. The tests
  say that they are not found.
- What a person means by a text. Without a mark, the order of a text can still
  be read wrongly.

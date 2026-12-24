# How text from right to left works

This page is for those who read no Arabic and no Hebrew.

## The string and the screen

Arabic and Hebrew are written from right to left. In a string, the first
character is the one that is read first, in every language. On the screen, the
first character of an Arabic word is at its right end.

So a program that draws the characters of a string one after the other from the
left shows Arabic and Hebrew the wrong way round, as `olleh` for `hello`.
The string is right. Only the drawing is wrong.

It is not enough to draw from the right. A number in a Hebrew text is read from
left to right: 1948 is `1948` there too. An English name in a Hebrew sentence is
read from left to right. A Hebrew name in an English sentence is read from right
to left. One line can have parts in both directions, and parts inside parts.

## Levels

The Unicode Bidirectional Algorithm gives a number to each character: its level.

- An even level is from left to right: 0, 2, 4.
- An odd level is from right to left: 1, 3, 5.
- A higher level is inside a lower one.

In an English paragraph, the English text has level 0. A Hebrew word in it has
level 1. A number inside a Hebrew phrase has level 2.

```smalltalk
| shalom |
shalom := String withAll: (#( 16r5E9 16r5DC 16r5D5 16r5DD ) collect: [ :each | each asCharacter ]).
(BidiParagraph on: 'a ' , shalom , ' 12') levels asArray. "#(0 0 1 1 1 1 1 2 2)"
```

A letter has a direction of its own. A space, a bracket and a full stop have
none. They take one from the text around them, and many of the rules say how.

## The direction of a paragraph

The paragraph has a direction too. It says at which side a line begins, and in
which order the parts of a line stand. When nobody says it, the first letter of
the paragraph tells. This is right for most texts, but not for a Hebrew
paragraph that begins with an English name. A program that knows the direction
should say it.

## Lines

The order of a line is made after the text is cut into lines. When a Hebrew
sentence takes two lines, the first line has the beginning of the sentence.
Reversing the whole paragraph first, and cutting it after, puts the end of the
sentence on the first line. This is a common fault.

## Marks

Some characters are invisible, and only change the order. An example is an
Arabic title that ends with C++, in an English sentence. The two images come from
the same words. In the second, the title is between two marks, so that C++ stays
at its end, which is the left.

![The sentence without marks and with marks](images/harfbuzz-titles.png)

The strongest marks can show any text in any order. That can be misused: see
[Safe text](safe-text.md).

## Two things that are not order

- **Mirrored characters.** An opening bracket is `(` in a text from left to right
  and looks like `)` in a text from right to left. The string has the same
  character. Only the drawing changes.
- **Joined letters.** Most Arabic letters join their neighbours, and have
  another form at the beginning, in the middle and at the end of a word. A
  shaping engine chooses the form. This library does not: see
  [Drawing](drawing.md).

## Words used here

| Word | Meaning |
|---|---|
| place in the string | the index of a character in the string, from 1 |
| visual index | the place of a character on its line, from 1 at the left |
| level | how deep a character is, and by that its direction |
| run | a part of a line where all characters have the same level |
| mark | an invisible character that changes the order |
| caret | the thin line where typed text goes |

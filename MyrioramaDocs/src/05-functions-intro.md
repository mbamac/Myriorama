<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Functions {#functions}

Functions calculate values you can’t write with operators alone, such as a sum, a date, or a loan payment. This chapter lists every function, grouped by category in the same order as Help > Functions Reference.

## Using functions {#using-functions}

Write a function in a formula by its name, followed by its arguments in parentheses, separated by commas or semicolons, such as `Total = SUM(January .. March)`. Function names can be written in uppercase or lowercase. A name can also start with `@`, such as `@SUM(Sales)`.

To insert a function while you write a formula, click Functions… in the formula bar, choose the function, and click Insert. The function goes into the formula with placeholders for the arguments that you must give. To read about functions without writing a formula, choose Help > Functions Reference.

## Reading a signature {#reading-a-signature}

Each function below starts with its signature, such as `ROUNDUP(x, n, [type])`:

- The words in parentheses are placeholders for the arguments.
- An argument in brackets is optional. You can leave out optional arguments from the end only.
- `list` stands for one or more values or references. A reference in a list stands for all the cells it names; empty cells of a range are left out. In `CHOOSE`, the list is the values to choose from, one per argument.
- `range`, `group`, and the `values` and `search` arguments of `LOOKUP` and the SELECT functions stand for one reference to a group, a category, or a range of items, which stands for all its cells.
- An argument followed by `, …` can be repeated: give as many as you need, such as the keys of the SELECT functions.
- A function without parentheses, such as `PI` or `TODAY`, is written by its name alone.

## Error and NA {#error-and-na}

In most functions, when an argument is `Error`, the result is `Error`; when an argument is `NA`, the result is `NA`; and when there are both, the result is `Error`. These functions follow their own rules:

- `IF` and `CHOOSE` look only at the condition or position and at the value they choose.
- `ISERR`, `ISNA`, `ISEMPTY`, `ISNUMBER`, and `ISSTRING` test values and never give `Error` or `NA` themselves.
- `COUNT`, `PURECOUNT`, `GROUPCOUNT`, and `SELECTCOUNT` count cells holding `Error` or `NA`.
- `LOOKUP` and the SELECT functions look only at the keys and at the values they choose.
- `N` and `S` look only at the first cell of their range.

Where a function expects a number, text counts as 0. A function gives `Error` when its result isn’t a finite number.

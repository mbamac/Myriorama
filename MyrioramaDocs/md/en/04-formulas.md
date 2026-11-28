<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Formulas {#formulas}

A formula calculates cells of a worksheet from other cells, using the names of items, groups, and categories. Formulas belong to the worksheet and are listed in the formula pane; they don’t live in cells.

## Writing a formula {#writing-a-formula}

1. Select the cells, item names, or category to calculate.
2. Press `=` or `+`, click New Formula in the toolbar, or choose Create > Formula (Shift-Command-F).
3. A new line opens in the formula pane with the name of the selection followed by `= `, such as `Profit = `. Type the rest of the formula.
4. Press Return.

Myriorama checks the formula when you press Return and calculates its cells. To write a formula without a selection, click the empty last line of the formula pane. To change a formula, double-click its line or select it and press F2. Press Esc to leave a line without changing it, and Option-Return to start a new line within a long formula.

### Pointing {#pointing}

While you type a formula, click a cell, an item name, or a category tile in the data pane to insert its name at the insertion point. Drag across cells to insert a range, Shift-click a cell to extend the pointed cell to a block, Shift-click another name of the same category to point at a range of items, and Shift-click a name of another category right after a pointed name to combine the two. The operators `= + - * / ^ & < >` typed right after a pointed name get a space on each side.

### Formula bar {#formula-bar}

While you type, the formula bar at the top of the formula pane offers buttons for the symbols `=`, `+`, `-`, `*`, `/`, `^`, `:`, `.`, `,`, and `( )`, and for:

- Functions… — opens a list of functions to search and insert. See [Functions](05-functions.md#using-functions).
- In — starts an `In` clause at the beginning of the line. See [Limiting a formula](#in-clause).
- This, Next, Prev — insert `[THIS]`, `[NEXT]`, and `[PREV]`. See [Positions](#positions).

## Formula syntax {#formula-syntax}

![The formula pane of the sample model with two formulas; the selected formula’s cells are marked in the data pane](images/04-formula-pane.png)

A formula has a left side, an equals sign, and a right side:

```
Profit = Sales - Costs
```

The left side names the cells the formula calculates; the right side says how. The left side must name items, groups, categories, or cells; it can’t be a function or a value. A formula without an equals sign isn’t accepted.

### Names {#names}

- Write a name as it is, including spaces: `This Year * 1.2`. Case doesn’t matter.
- A name containing one of the characters `= + * / ^ . [ ] : , ; ( ) & < > " '` or the characters `//`, a name starting with a digit, a space, or a hyphen, and a name with spaces at its ends go in apostrophes: `'Sales/East'`. A hyphen inside a name needs no apostrophes: `Year-End`. Write an apostrophe inside such a name twice.
- A group name stands for all its members; a category name stands for all its items.
- When members of different groups share a name, write the name with its group, separated by a period: `Europe.Total`. A group can be written with its outer groups too: `Outer.Inner.Item`.
- Join names of different categories with a colon to name the cells where they meet: `Sales:January`. Each category can appear only once.

### Ranges {#ranges}

Two names joined by `..` stand for all items from the first to the second: `January .. March`. A group at either end stands for its first or last member.

### Positions {#positions}

A word or number in brackets after a category or group name stands for an item by its position. Positions can’t follow the name of an item.

- `[THIS]` — the item of the cell being calculated.
- `[PREV]` and `[NEXT]` — the item before and after it.
- `[FIRST]` and `[LAST]` — the first and last item.
- `[n]` — the item at position n, counting from 1.
- A word can take an offset: `[PREV-1]` is two items back, `[NEXT+2]` three items ahead.

For example, in a worksheet with the categories `Account` (items `Balance`, `Income`, `Expenses`) and `Month`, the formula `Balance:Month[THIS] = Balance:Month[PREV] + Income:Month[THIS] - Expenses:Month[THIS]` writes a running balance. On the left side only `[THIS]` and position numbers can be used. A formula can’t use both `PREV` and `NEXT` in the same category, and all position words in a formula must refer to the same category or group. Position words can’t be used in an `In` clause, at the ends of a range, or with another worksheet; position numbers can be used at the ends of a range.

### Limiting a formula with In {#in-clause}

An `In` clause at the start of a formula, followed by a comma or a semicolon, limits the cells it calculates:

```
In Europe, Total = SUM(Planes .. Automobiles)
```

This formula calculates `Total` only in the cells of `Europe`.

### Values and operators {#values-and-operators}

- Numbers, such as `1.5`; texts in quotation marks, such as `"East"`; and the values `TRUE` (1), `FALSE` (0), `NA`, `ERR`, `PI`, `RAND`, `NOW`, and `TODAY`.
- Operators, from the lowest to the highest precedence: `&` (joins texts); `#AND#` and `#OR#`; `#NOT#`; `<=` and `>=`; `<`, `>`, `=`, and `<>`; `+` and `-`; `*` and `/`; a minus sign before a value; `^` (power). Use parentheses to change the order.
- Functions, such as `SUM(January .. March)`. See [Functions](05-functions.md).
- `//` starts a comment that runs to the end of the formula.

### References to other worksheets {#other-worksheets}

Write the name of another worksheet of the model followed by `::` to use its cells: `Retail::Sales`. Inside a function, put the worksheet name in the argument: `SUM(Retail::Sales)`. Categories of the two worksheets are matched by name. A worksheet name before `::` can contain a hyphen, such as `Sales-East::Total`, when the model has a worksheet with that name; otherwise the hyphen is a minus sign.

## Checking formulas {#checking-formulas}

Each formula line shows its state with an icon: Checked, Error, Mismatch, Circular, or Unchecked. See [Formula](02-concepts.md#formula) for what they mean. When Inline formula errors is on, a message below a line with a problem says what’s wrong; otherwise, click the icon of the line to see the message in the status bar. See [Formula messages](15-troubleshooting.md#formula-messages).

When Auto-check formulas is off, formulas you change stay Unchecked and aren’t calculated. To check them, choose Worksheet > Check Formulas (Command-K), which checks the selected formulas, or all formulas when none is selected. Clicking the icon of an unchecked formula checks it.

## Priority and overlap {#priority-and-overlap}

When two formulas calculate the same cell, the formula with the higher line number wins. To change the priority of a formula, drag its line to another place in the formula pane. The empty last line always stays last.

When Overlap info is On, lines say which formulas they overlap: Overlaps formula 2, Overlapped by formulas 3, 4. When it’s Audit, lines also list cells where entered values cover the formula’s results. When the selected formula overlaps others, click Formula Overlap in the status bar, or Control-click the line and choose Formula Overlap…. The popover lists the formulas that share cells with it. Drag the handle of the selected formula down to raise its priority, or up to lower it.

## Marking cells {#marking-cells}

Marking shows which cells a formula calculates. With a formula line selected, choose Worksheet > Mark Cells (Shift-Command-M): the cells the formula calculates are marked in the data pane in the marking color, dark where the formula calculates them and light where another formula or an entered value covers them. With cells selected and no formula selected, choose Worksheet > Mark Formulas to mark the formula lines that calculate those cells.

When Auto-mark calculated cells is on in the Formulas tab of the inspector, selecting a formula marks its cells without the command. The Formulas tab, with Auto-check formulas, Inline formula errors, and Overlap info, appears while a formula is selected or being typed. When Auto-mark calculating formulas is on in the View tab, shown while no formula is selected, selecting cells marks their formulas. To change the marking color, see [Settings](12-settings.md#marking-color).

## Recalculation {#recalculation}

Myriorama recalculates formulas when their data changes. To recalculate only when you ask, open the Recalc tab of the inspector and set Recalculate to Manually; when results are out of date, the Calc button in the status bar is highlighted. Click Calc or choose Worksheet > Recalculate (Command-=) to recalculate.

### Circular references {#circular-references}

When cells depend on each other, their formulas show Circular and a circular-arrows button appears in the status bar; click it to go to the first such formula. Myriorama repeats the calculation of these cells the number of times set in Iterations in the Recalc tab (1 to 32,767).

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Concepts {#concepts}

Myriorama names data by what it means instead of by where it stands. This chapter defines the terms the rest of the help uses.

## Model {#model}

A model is one Myriorama document. It holds worksheets, presentations, the model settings, and the number formats you defined. Each model is saved as one file with the extension `.myriorama`. See [Files](13-files.md).

## Worksheet {#worksheet}

A worksheet holds one set of data: its categories, items, cells, formulas, and views. A model has at least one worksheet; a new model starts with `Worksheet1`. To add a worksheet, choose Create > Worksheet. Worksheets are listed in the sidebar. Formulas can use data of another worksheet; see [References to other worksheets](04-formulas.md#other-worksheets).

## Category {#category}

A category is a list of related items, such as months, products, or regions. A worksheet has at least one and at most 12 categories. A category always has at least one item. New categories get default names such as `Category A` and `Category B`; the letter stays with the category when you rename it and is used in the default names of its items. To add a category, choose Create > Category. See [Adding categories](03-data.md#adding-categories).

## Item {#item}

An item is one member of a category, such as `January` in the category `Months`. Items are the row and column names of the table. Item names:

- Can’t be empty and can’t contain line breaks. Spaces at the start and end are removed.
- Must differ from the names of the categories, from the items and groups of the other categories, and from the other items and groups in the same group. Items in different groups of one category can share a name. Names are compared without regard to case, but letters with accents differ from letters without them.

Items you add without a name get default names, such as `Item A1`, `Item A2`. The number keeps growing when you delete items. See [Adding items](03-data.md#adding-items).

## Group {#group}

A group is a named run of neighboring items of one category, such as `Q1` for `January`, `February`, and `March`. Groups can contain other groups, up to eight levels deep. A group can have a summary: an item at the end of the group that calculates a total, an average, or another figure from its members. You can collapse a group with a summary to show only its name and the summary. See [Groups](03-data.md#groups).

## Cell {#cell}

A cell holds one value. There is one cell for every combination of one item from each category of the worksheet. A cell’s name lists its items, separated by colons, starting with the item of the most recently created category, such as `Item B1:Item A1`. The name doesn’t change when you rearrange the view. The status bar shows the name of the selected cell.

A cell can hold a number, a text, a date or time, or nothing. Formulas can also put `Error` (the calculation failed) or `NA` (a value isn’t available) in a cell. To enter them yourself, type `@ERR` or `@NA`.

## Formula {#formula}

A formula calculates cells from other cells, using item names, such as `Profit = Sales - Costs`. Formulas belong to the worksheet, not to cells: one formula can fill a whole row, column, or table. The formulas of a worksheet are listed in the formula pane; the number of a formula’s line is its priority, so when two formulas calculate the same cell, the one with the higher number, lower in the list, wins. A value you enter in a cell takes the place of a calculated result. Each formula has a state:

- Checked — the formula is correct and calculates.
- Error — the formula can’t be understood, such as a misspelled name; a message says what’s wrong.
- Mismatch — the two sides of the formula cover different numbers of items.
- Circular — cells calculated by the formula depend on each other.
- Unchecked — the formula was changed while automatic checking is off and isn’t calculated until you check it.

See [Formulas](04-formulas.md).

## View {#view}

A view is one arrangement of a worksheet’s data. It places each category in one of three areas: rows, columns, or pages. Moving a category tile to another area rearranges the table without changing the data. A worksheet can have up to 16 views; each view keeps its own selection, hidden items, settings, note, and print setup, and can have its own styles. See [Views](06-views.md).

## Page {#page}

A category in the pages area shows one item at a time, like the pages of a book. The table shows the cells of that item; use the arrows next to the category tile to go to the other items. See [Pages](06-views.md#pages).

## Hidden items {#hidden-items}

A view can hide items without deleting them. When Item markers is on in the view settings, a marker on the edge of the item names shows where items are hidden; double-click it to show them again. You can hide an item everywhere in the view, or only where it occurs together with particular items of another category in the same area. A view always shows at least one item of each category. See [Hiding and showing items](03-data.md#hiding-items).

## Style {#style}

A style is the look of cells, item names, and lines: number format, font, colors, borders, and alignment. Styles normally belong to the worksheet and appear in all of its views. When you turn off Apply styles to all views for a view, the view gets its own copy of the styles. See [Formats and styles](07-formats-and-styles.md).

## Number format {#number-format}

A number format sets how a value appears in a cell without changing the value, such as `1,234.50`, `$1,235`, or `3/14/26`. The decimal and thousands separators and the currency symbol follow your region settings. See [Number formats](07-formats-and-styles.md#number-formats).

## Presentation {#presentation}

A presentation is a set of pages on which you place lines, ovals, rectangles, text blocks, pictures, hotviews, and charts. Presentations are listed in the sidebar under Presentations. See [Presentations](08-presentations.md).

## Hotview {#hotview}

A hotview is a live copy of a view, or of part of it, placed in a presentation. When the data changes, the hotview changes too. If you delete the view or its worksheet, its hotviews and charts become pictures that keep their last look. See [Hotviews](08-presentations.md#hotviews).

## Chart {#chart}

A chart draws the data of a view, or of part of it, in a presentation. Like a hotview, it follows the data, and it becomes a picture when you delete its view or worksheet. See [Charts](08-presentations.md#charts).

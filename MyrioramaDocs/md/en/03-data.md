<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Working with data {#working-with-data}

This chapter explains how to enter data, name and organize items and categories, and change many cells at once.

## Selecting {#selecting}

- Click a cell to select it. Shift-click another cell, or drag, to select a block of cells.
- Click an item name to select the item: its name and all its cells. Shift-click another name of the same category to select a run of items.
- With item names selected, Shift-click names of another category to narrow the selection to the cells where both meet.
- With item names selected, Command-click a name to keep only the names selected, or Command-click a cell to keep only the cells. Edit > Select Item Names and Edit > Select Cells Only do the same.
- Click a category tile to select the category.
- Click the box where the row and column names meet to select all cells of the page shown. Command-A does the same; with item names selected, it selects all items of their category.

Use the arrow keys to move the selection; Shift with an arrow key extends it, and Command with an arrow key goes to the edge of the table. Tab moves one cell to the right and Shift-Tab one cell to the left. Home and End go to the first and last cell of the page.

## Entering data in cells {#entering-data}

Select a cell and start typing; what you type replaces the contents of the cell. Typing `=` or `+` first starts a formula instead; see [Formulas](04-formulas.md). To change the contents of a cell, double-click it, press F2, or choose Edit > Edit Selection. Press Return to finish and stay in the cell, or Tab to finish and move to the next cell; press Esc to cancel. When you typed over a cell, the arrow keys also finish and move.

Myriorama recognizes what you enter:

- A number, with or without a currency symbol, thousands separators, a percent sign, parentheses for a negative number, or an exponent, such as `$1,200`, `15%`, `(40)`, or `1.5E3`.
- A date or a time, written as your region writes them, such as `3/14/26` or `9:30 AM`.
- Anything else is text. To enter text that looks like a number, start it with a quotation mark (`"`); the quotation mark isn’t kept.
- `@NA` enters the value NA, and `@ERR` enters the value Error.

When Auto-format cells is on in Settings, a cell with the General number format takes the format of what you enter: entering `$1,200` shows the cell as currency. See [Settings](12-settings.md#auto-format-cells).

A value you enter in a cell that a formula calculates replaces the calculated value; the status bar says This value overrides a calculated value, with an Undo button.

To remove values you entered, select the cells and press Delete. Values calculated by formulas stay. Delete empties the selected cells on the pages the selection covers; when you selected the cells through item names, it empties them on every page.

## Adding items {#adding-items}

Select an item name first, then:

- To add an item after it, press Return, click Add Item in the toolbar, or choose Edit > Add Item.
- To add an item before it, press Shift-Return or choose Edit > Add Item Before.

The new item continues the series of the name next to it, such as `Q2` after `Q1` or `February` after `January`, or gets a default name such as `Item A2`. Its name is selected so that you can type a new one; press Return to keep it. An item added next to a member of a group joins that group. When Replicate styles when adding items is on in Settings, the new item takes the styles and size of the item it’s added next to.

To add several items at once, select an item name and choose Create > Items…. Enter the number of items (1 to 10,000), and optionally the name of the first item, and select Create items before selection to add them before the selected item. Click Create.

You can also drag in the worksheet grid, the area outside the table. Start a drag in the first row below the table to add rows, or in the first column to the right of it to add columns; the items are added after the last item of the innermost category, and their names appear while you drag. Drag back to remove empty items from the end; items with data, including calculated values, stay, and the status bar says so. The settings Show worksheet grid in Settings and Worksheet grid in the view settings only show the grid lines; dragging works either way.

## Renaming items and categories {#renaming}

Double-click an item name or a category tile, or select it and press F2, then type the new name and press Return. Formulas that use the old name, in this worksheet and in others, are updated to the new one. If the name is empty, contains a line break, or is already used, the status bar says why and the name stays open for editing.

## Deleting items {#deleting-items}

Select item names and press Delete, or choose Edit > Delete Item (Delete Items when several items are selected). The items and their cells go. If any of the cells held data, the status bar says how many, with an Undo button. A category always keeps at least one item.

## Adding categories {#adding-categories}

Choose Create > Category or Edit > Add Category, click Add Category in the toolbar, or select a category tile and press Return. The new category goes next to the selected tile, on its outer side; with no tile selected, it goes to the end of the rows. It gets one item, and its name is selected so that you can type a new one. A worksheet can have up to 12 categories.

To delete a category, delete all of its items but one, select its tile, and press Delete or choose Edit > Delete Category. A worksheet always keeps at least one category.

## Moving items {#moving-items}

To change the order of items, select their names and Option-drag them onto another name of the same category. The items go before or after that name, depending on which half of the name you drop on, and join its group. They keep their cells and formulas. A group summary can’t be moved. To order items by their names or by the values of their cells, see [Sorting items](#sorting-items).

## Groups {#groups}

A group gives a name to neighboring items of one category.

1. Select the item names to group. They must stand next to each other in one group or at the top of the category.
2. Choose Create > Item Group, or click Group in the toolbar.
3. Type a name for the group and press Return.

When Automatic group summary is set in Settings, the new group gets that summary at once. Groups can contain other groups, up to eight levels deep.

To remove a group but keep its items, select the group name and choose Worksheet > Ungroup Items. Its summary becomes an ordinary item. To delete a group with its items, select the group name and press Delete.

### Group summaries {#group-summaries}

A summary is an item at the end of a group. To add one, select the group name and choose Worksheet > Add Group Summary…, or click Group Summary in the toolbar. Choose Total, Average, Minimum, Maximum, Count, Standard Deviation, or Custom, and click Add. Each choice but Custom adds a formula that calculates the summary from the members, such as `GROUPSUM`; a Custom summary is an empty item for your own formula. A group has at most one summary.

### Collapsing groups {#collapsing-groups}

A group with a summary can be collapsed to show only its name and the summary. Select the group name and choose Worksheet > Collapse Group; choose Worksheet > Expand Group to show the members again. You can also double-click the marker of a collapsed group to expand it. Collapsing applies only to the current view.

## Hiding and showing items {#hiding-items}

To hide items in the current view, select their names and choose Worksheet > Hide Items or click Hide Items in the toolbar. Selecting cells and choosing Hide Items hides their rows. Hidden items aren’t deleted, and formulas still calculate them.

To hide items only where they occur with particular items of another category in the same area, select the names, Shift-click the names of the other category, and choose Hide Items.

When Item markers is on in the view settings, a marker on the edge of the names shows where items are hidden. To show items again:

- Double-click the marker.
- Select the names or cells next to the marker and choose Worksheet > Show Items.
- Choose Worksheet > Show All or click Show All in the toolbar to show all hidden items of the view.

A view must show at least one item of each category. When hiding would leave none, Myriorama doesn’t hide the items, and the status bar says why.

You can also hide items by dragging the edge of an item name of the innermost category until the row or column is narrower than 3 points; the status bar shows Hide.

## Sorting items {#sorting-items}

Sorting changes the order of items in every view.

1. Select the names of the items to sort.
2. Choose Worksheet > Sort Items….
3. For Sort by, choose Item names or Cell contents.
4. When sorting by cell contents, choose up to three keys. A key is a combination of items of the other categories, such as `West:Sales`; its cells decide the order. Later keys decide between items the earlier keys leave equal. To pick a key in the table, click Choose in Grid and click a cell or a name of another category; press Esc to go back without picking.
5. Choose Ascending or Descending, for each key when sorting by cell contents. Ignore case, on by default, makes capital and small letters equal.
6. Click Sort.

Only the selected items are sorted, within their group and in the places they took. Group summaries stay last, and empty values go last in both directions. Names that read as numbers sort as numbers. Numbers go before or after texts as set in Sort numbers in Settings; Error and NA come after texts.

## Data Fill {#data-fill}

Data Fill fills the selected cells, or the selected item names, with a series of numbers, dates, or times.

1. Select the cells to fill. To fill item names, select the names and choose Edit > Select Item Names.
2. Choose Worksheet > Data Fill….
3. Enter Start, Step, and optionally End.
4. For Step type, choose Linear (add the step), Geometric (multiply by the step), or By days, By weeks, By months, or By years for dates.
5. For Fill, choose By row or By column. This choice isn’t available for item names.
6. Click Fill.

An empty Start or Step means 1 (an empty Step means 2 for Geometric); for dates, an empty Start means today. The fill stops at End or at the last selected cell. When End lies the other way from Start, only Start is filled. To fill times, enter the step as a time, such as `0:30`. Item names can’t be filled with times; a name that’s already used stops the fill. When filled values cover calculated values, the status bar says so, with an Undo button.

## Cutting, copying, and pasting {#copy-and-paste}

Use Edit > Cut, Edit > Copy, and Edit > Paste on cells, on items, and on formula lines.

- Copy takes the selected cells, or the selected items with their cells, or the selected item names. Calculated cells are copied as their values, with their styles. Other apps get the cells as text separated by tabs.
- Cut copies and then removes the selection in one step: cells lose the values you entered, and items go with their cells. Names alone can’t be cut.
- Paste puts cells at the top left of the selection and items after the selected item. After Edit > Select Item Names, pasting replaces the selected names. Text from another app is read as if you typed it; with an item name selected, its lines become new items.

The status bar tells you when only the cells that fit in the worksheet were pasted, when pasted values cover calculated values, and when some cells were left out because the categories have different numbers of items.

### Paste Special {#paste-special}

Choose Edit > Paste Special… to choose what to paste:

- Values, Styles, or both.
- For values: Replace existing values, Add to existing values, Subtract from existing values, or Paste into empty cells only. Adding and subtracting count values that aren’t numbers as 0.
- Transpose rows and columns, to turn rows of the copied block into columns.

Paste Special isn’t available when only names, a category tile, or formulas are selected.

## Clearing cells {#clearing-cells}

Choose Edit > Clear… to choose what to remove from the selected cells:

- Data only — removes the values you entered; values calculated by formulas come back.
- Data & calculated values — also covers calculated values with empty cells; the formulas stay.
- Styles only — removes the styles and keeps the data.

Click Clear. Clear… works on the same pages as Delete.

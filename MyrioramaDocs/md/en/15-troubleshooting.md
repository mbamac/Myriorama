<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Troubleshooting {#troubleshooting}

Myriorama says why it didn’t do something, or what to look at after a change. Most messages appear in the status bar; while a sheet is open, its messages appear in the sheet. When a change can be undone, an Undo button appears next to the message in the status bar. This chapter lists the messages, what causes them, and what to do. In the messages below, an ellipsis (…), with or without quotation marks, stands for text Myriorama fills in, such as a name, a function, or a list of worksheets.

## Names {#name-messages}

| Message | Cause | What to do |
|---|---|---|
| The name “…” is already used by another item or category. | The name is used by a category, or by an item or group elsewhere in the worksheet. | Choose another name. Items in different groups of the same category can share a name. |
| A name can’t be empty. | You cleared the name. | Type a name, or press Esc. |
| A name can’t contain line breaks. | The name has a line break. | Remove the line break. |
| The name “…” is already used by another worksheet. | Worksheet names must be unique. | Choose another name. |
| The name “…” is already used by another view of this worksheet. | View names must be unique within a worksheet. | Choose another name. |
| Another part of the model is named “…”. | A presentation, or a worksheet when you rename a presentation, already has the name. | Choose another name. |

## Items and categories {#item-messages}

| Message | Cause | What to do |
|---|---|---|
| A category must keep at least one item. | You tried to delete all items of a category. | Keep one item. To remove the category, delete all items but one, then delete the category. |
| Deleted 1 cell with data. / Deleted … cells with data. | You deleted items or a group whose cells held data. | Click Undo if you didn’t mean to delete them. |
| A worksheet can have at most 12 categories. | The worksheet has 12 categories. | Use items of an existing category instead. |
| An area can hold at most 4 categories. | The rows, columns, or pages already hold four categories. | Move a category to another area first. |
| A worksheet must keep at least one category. | You tried to delete the last category. | — |
| Delete all items but one before deleting the category. | The category has more than one item. | Delete its items until one is left. |
| Rows and columns with data are not removed. | You dragged back over items with data in the worksheet grid. | Clear the data first if you want to remove them. |
| Drag to add or remove items | A hint while the pointer is over the worksheet grid. | See [Adding items](03-data.md#adding-items). |

## Groups {#group-messages}

| Message | Cause | What to do |
|---|---|---|
| Only items next to each other in one group can be grouped. | The selected items aren’t neighbors in one group. | Select a run of neighboring items, or move them together first. |
| Groups can be nested at most 8 levels deep. | The new group would be the ninth level. | Group fewer levels. |
| A group summary can’t be moved into another group. | You tried to move a summary. | Move the other items instead. |
| Add a group summary before collapsing the group. | Only groups with a summary collapse. | Choose Worksheet > Add Group Summary… first. |
| The group already has a summary. | A group has at most one summary. | — |
| Select the name of a group first. | A group command needs a selected group name. | Click the group name. |

## Views and worksheets {#view-messages}

| Message | Cause | What to do |
|---|---|---|
| A model must keep at least one worksheet. | You tried to delete the last worksheet. | — |
| A view must show at least one item of each category. | Hiding would leave a category without items in the view. | Hide fewer items. |
| A worksheet can have at most 16 views. | The worksheet has 16 views. | Delete a view you don’t need. |
| Hotviews and charts of the deleted view became pictures. | You deleted a view or worksheet shown in presentations. | Click Undo to get the view back with its live hotviews and charts. |

## Data and calculation {#data-messages}

| Message | Cause | What to do |
|---|---|---|
| This value overrides a calculated value. | You entered a value in a cell a formula calculates. | Click Undo to get the calculated value back. |
| Pasted values cover calculated values. | Pasted cells are calculated by formulas. | Click Undo if you meant to keep the results. |
| Filled values cover calculated values. | Data Fill filled cells calculated by formulas. | Click Undo if you meant to keep the results. |
| Only the cells that fit in the worksheet were pasted. | The copied block is larger than the space from the selection. | Click Undo, add items, and paste again, or paste at another place. |
| Some cells were left out: the other categories have different numbers of items. | You pasted items with their cells, and the other categories of the target have different numbers of items. | Check the pasted cells, or click Undo. |
| Copied cells can’t be pasted as items. Select a cell to paste cells. | You pasted cells or formulas with item names selected. | Select a cell and paste again. |
| Start must be a number, a date or a time. (also Step, End) | A Data Fill field can’t be read. | Correct the field. |
| To fill times, enter the step as a time, such as 0:30. | Start is a time but Step isn’t. | Enter the step as a time. |
| Item names can’t be filled with times. | You filled item names with times. | Use numbers or dates. |
| A geometric fill needs a start and a step other than 0. | Start or Step is 0 with Geometric. | Change Start or Step. |
| Cells depend on each other in … | Formulas form a circle in the listed worksheets. This is the help tag of the circular-arrows button in the status bar. | Click the button to go to the formula; see [Circular references](04-formulas.md#circular-references). |
| Some formulas have errors or warnings | A formula has the state Error or Mismatch. This is the help tag of the warning triangle in the status bar. | Click the triangle to go to the first one. |
| Results are out of date | Recalculation is manual and data changed. This is the help tag of the highlighted Calc button. | Click Calc. |

## Formula messages {#formula-messages}

These messages appear below a formula line when you aren’t editing it. When Inline formula errors is off, click the state icon of the line to see the message in the status bar.

| Message | What to do |
|---|---|
| Nothing in this worksheet is named “…”. Did you mean “…”? | Correct the name, or use the suggested one. |
| More than one item is named “…”. Write it with its group, like … | Write the name with its group, such as `Europe.Total`. |
| There is no function named “…”. | Correct the function name; see [Functions](05-functions.md). |
| A closing parenthesis is missing. / There is an extra closing parenthesis. | Match the parentheses. |
| A closing quotation mark is missing. / A closing apostrophe is missing. / A closing bracket is missing. | Add the closing character. |
| Something is missing after “…”. | Complete the formula after that point. |
| This formula needs an equals sign. | Write the formula as `left side = right side`. |
| The left side of a formula must name items or cells. | Put names of items, groups, categories, or cells on the left. |
| “…” can’t be used here. | Remove or move what the message names. |
| … needs 1 value. / … needs … values. / … needs at least 1 value. / … needs at least … values. / … needs … to … values. / … takes no values. | Give the function the number of arguments its signature shows. |
| … needs a reference to cells as value …. | Give a name or a range for that argument, not a number. |
| “…” and “…” are both in …; a reference can name only one item from each category. | Join names of different categories only. |
| A formula can’t use both PREV and NEXT in the same category. | Use only one of them. |
| PREV, NEXT and THIS can’t be used after In. | Remove position words from the In clause. |
| All position words in a formula must follow the same category. | Use position words with one category or group. |
| Only [THIS] or a position number can be used on the left side. | Change the left side. |
| Position words can’t be used with another worksheet. | Remove position words from references to other worksheets. |
| Put the worksheet name inside the function, like SUM(Retail::B). | Write `SUM(Retail::Sales)`, not `Retail::SUM(Sales)`. |
| The two sides of this formula cover a different number of items; some cells may show Error or stay empty. | Make both sides cover the same items, or accept the Mismatch state. |
| These cells depend on each other; results are found by repeating the calculation. | See [Circular references](04-formulas.md#circular-references). |

## Formats {#format-messages}

These messages appear in the Formats sheet. See [Format codes](07-formats-and-styles.md#format-codes).

| Message | What to do |
|---|---|
| This format is already in the list. | Use the format from the list. |
| This format can’t be used. | Correct the code. |
| A format can have at most three sections. | Remove extra semicolons. |
| A backslash must be followed by a character. | Add the character, or remove the backslash. |
| The quotation mark isn’t closed. | Add the closing quotation mark. |

## Files {#file-messages}

| Message | Cause | What to do |
|---|---|---|
| This model was made with a newer version of Myriorama. | The file comes from a newer version; an alert says so. | Open it with the newer version. |
| This file isn’t a Myriorama model or is damaged. | The file can’t be read. | Open a copy saved earlier, if you have one. |
| The file can’t be opened. | Import Text can’t read the file; the status bar says so. | Check that the file exists and that you can read it. |
| The file can’t be read in this encoding. | The chosen encoding doesn’t fit the file; the Import Text sheet says so under the preview. | Choose another encoding, or Automatic. |
| The file is empty. | The text file has no data; the Import Text sheet says so. | Choose another file. |
| Some item names were changed to keep them unique. | Names in the imported file repeat or are empty; the message appears in the window of the new model or worksheet. | Check the renamed items. |
| The text file couldn’t be saved. | Export Text couldn’t write the file. | Choose another place or name. |

## Charts {#chart-messages}

| Message | What to do |
|---|---|
| A scatter chart needs two series. | Appears in the chart. Make a chart of data with two series, or choose another chart type. |
| Select one chart to change it. | Appears in the Chart tab. Select a single chart. |

## Other messages and hints {#hints}

| Text | Where and when | Meaning |
|---|---|---|
| Overlaps formula … / Overlaps formulas … | Below a formula line, when Overlap info is On or Audit | Formulas with the listed numbers calculate some of the same cells with lower priority. |
| Overlapped by formula … / Overlapped by formulas … | Below a formula line, when Overlap info is On or Audit | Formulas with the listed numbers win in some of this formula’s cells. |
| Values entered over results: … (and … more) | Below a formula line, when Overlap info is Audit | Cells where entered values cover the formula’s results. |
| Click to change formula priority | Help tag of the Formula Overlap button | See [Priority and overlap](04-formulas.md#priority-and-overlap). |
| Click a cell or a name of another category for the sort key; Esc goes back. | Status bar, after Choose in Grid in Sort Items | Click in the table to pick the key. |
| Width: …, Height: …, Hide | Status bar, while you drag the edge of an item name | The new size; Hide means the item will be hidden. |
| Drag to draw a line. (an oval, a rectangle, a text block) | Presentation, with a drawing tool chosen | Drag on the page. |
| View not found | In a hotview whose view is missing | The view of the hotview isn’t there. |
| Values calculated by formulas aren’t shown. | Quick Look preview | Calculating took more than 2 seconds. Open the model in Myriorama to see the values. |
| Only part of this view fits on the page. | Quick Look preview | The table is larger than the preview page. |

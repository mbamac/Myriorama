<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Menus {#menus}

This chapter lists the commands Myriorama adds to the menu bar, menu by menu. Standard commands of macOS, such as File > Open or Window > Minimize, work as in other apps and aren’t described here. Without a model window, only About Myriorama, Settings…, Functions Reference, and Open Sample Model are available. While the window shows a presentation, commands for cells, items, and formulas are unavailable; Import Text…, Export Text…, Page Setup…, Print…, Create > Worksheet, Create > Presentation, Recalculate, Open in New Window, and the inspector commands still work. While the window shows a view, the Presentation menu and Create > Draw are unavailable. Most commands are also unavailable while you’re editing a cell, a name, or a formula.

## Myriorama menu {#myriorama-menu}

### About Myriorama {#about-myriorama}

Shows the version of Myriorama.

### Settings… {#settings-command}

Opens the settings of the app (Command-Comma). See [Settings](12-settings.md).

## File menu {#file-menu}

Besides the standard commands New, Open, Open Recent, Close, Save, Duplicate, Rename, Move To, and Revert To, the File menu has:

### Import Text… {#import-text}

Reads a text file into a new model or a new worksheet. See [Importing text](13-files.md#importing-text).

### Export Text… {#export-text}

Writes the current view, the open views, or the whole model to a text file. See [Exporting text](13-files.md#exporting-text).

### Page Setup… {#page-setup-command}

Sets the paper, margins, header, and footer of the view or presentation shown (Shift-Command-P). See [Page Setup](09-printing.md#page-setup).

### Print… {#print-command}

Prints the view or presentation shown (Command-P). See [Printing](09-printing.md#printing-pages).

## Edit menu {#edit-menu}

### Undo and Redo {#undo-redo}

Undo the last change, or redo it (Command-Z, Shift-Command-Z). The menu names the change.

### Cut, Copy, and Paste {#cut-copy-paste}

Work on cells, items, formula lines, views in the sidebar, and objects in presentations (Command-X, Command-C, Command-V). See [Cutting, copying, and pasting](03-data.md#copy-and-paste).

### Paste Special… {#paste-special-command}

Pastes values, styles, or both, with options (Option-Command-V). In a presentation, pastes a picture or text. Unavailable when there’s nothing to paste, and when item names, whole items, a category, or formulas are selected. See [Paste Special](03-data.md#paste-special).

### Clear… {#clear-command}

Removes data or styles from the selected cells (Option-Command-Delete). Unavailable when no cells are selected or when formulas are selected. See [Clearing cells](03-data.md#clearing-cells).

### Delete {#delete-command}

Deletes the selection. The command is named after what’s selected: Delete Item, Delete Items, Delete Group, Delete Category, Delete Formulas, or, in a presentation, Delete. Delete Category is available only for a category with a single item, when the worksheet has other categories. In the data pane, the Delete key does the same.

### Select Item Names {#select-item-names}

Selects only the names of the selected items. Unavailable when no items are selected.

### Select Cells Only {#select-cells-only}

Selects only the cells of the selected items. Unavailable when no items are selected.

### Add Item {#add-item-command}

Adds an item after the selected one. Unavailable unless an item name is selected. In the data pane, Return does the same. See [Adding items](03-data.md#adding-items).

### Add Item Before {#add-item-before-command}

Adds an item before the selected one. Unavailable unless an item name is selected. In the data pane, Shift-Return does the same.

### Add Category {#add-category-command}

Adds a category next to the selected tile, or at the end of the rows when no tile is selected. Unavailable when the worksheet has 12 categories. See [Adding categories](03-data.md#adding-categories).

### Edit Selection {#edit-selection}

Starts editing the selected cell or name. In the data pane, F2 does the same.

## View menu {#view-menu}

Besides the standard commands for tabs and full screen, the View menu has:

### Show Formula Pane and Hide Formula Pane {#formula-pane-command}

Show or hide the formula pane (Option-Command-P). Unavailable in a presentation.

### Show Inspector and Hide Inspector {#inspector-command}

Show or hide the inspector (Option-Command-I).

## Create menu {#create-menu}

### Worksheet {#create-worksheet}

Adds a worksheet to the model and shows it.

### View {#create-view}

Adds a copy of the current view and shows it. Unavailable when the worksheet has 16 views, and in a presentation.

### Formula {#create-formula}

Starts a formula for the selection (Shift-Command-F). Unavailable while you’re typing a formula. See [Writing a formula](04-formulas.md#writing-a-formula).

### Category {#create-category}

Adds a category, like Edit > Add Category.

### Item Group {#create-item-group}

Groups the selected items (Option-Command-G). See [Groups](03-data.md#groups).

### Items… {#create-items}

Adds several items at once. Unavailable unless an item name is selected. See [Adding items](03-data.md#adding-items).

### Presentation {#create-presentation}

Adds an empty presentation and shows it.

### Chart {#create-chart}

Makes a chart of the selection in a new presentation, or in one you choose when the model already has presentations. Unavailable when the selection would give no series or more than 23 series, and in a presentation. See [Charts](08-presentations.md#charts).

### Hotview {#create-hotview}

Makes a hotview of the selection in a new presentation, or in one you choose when the model already has presentations. Unavailable in a presentation. See [Hotviews](08-presentations.md#hotviews).

### Draw {#create-draw}

Chooses the Line, Oval, Rectangle, or Text Block tool. Available only in a presentation. See [Drawing](08-presentations.md#drawing).

## Worksheet menu {#worksheet-menu}

### Add Group Summary… {#add-group-summary}

Adds a summary to the selected group. Unavailable when the group already has a summary. See [Group summaries](03-data.md#group-summaries).

### Collapse Group and Expand Group {#collapse-expand-group}

Show only the summary of the selected group, or all its members again. Collapse Group needs a group with a summary that isn’t collapsed; Expand Group needs a collapsed group.

### Ungroup Items {#ungroup-items}

Removes the selected groups and keeps their items. Unavailable when no group is selected.

### Hide Items {#hide-items}

Hides the selected items in the current view (Shift-Command-H). Unavailable when nothing can be hidden. See [Hiding and showing items](03-data.md#hiding-items).

### Show Items {#show-items}

Shows the items hidden between or next to the selected names or cells. Unavailable when there are none.

### Show All {#show-all}

Shows all hidden items of the view. Unavailable when nothing is hidden.

### Data Fill… {#data-fill-command}

Fills the selection with a series. Unavailable when formulas or a category are selected. See [Data Fill](03-data.md#data-fill).

### Sort Items… {#sort-items-command}

Sorts the selected items. Available when items or their names are selected, but not when only their cells are selected. See [Sorting items](03-data.md#sorting-items).

### Check Formulas {#check-formulas}

Checks unchecked formulas (Command-K): the selected ones, or all of them when none is selected. Available only when there are unchecked formulas among them. See [Checking formulas](04-formulas.md#checking-formulas).

### Mark Formulas and Mark Cells {#mark-formulas-cells}

Marks the formulas that calculate the selected cells, or, with a formula selected, the cells it calculates (Shift-Command-M). Unavailable when two or more formulas are selected. See [Marking cells](04-formulas.md#marking-cells).

### Recalculate {#recalculate}

Recalculates all formulas (Command-=). See [Recalculation](04-formulas.md#recalculation).

### Add Page Break and Clear Page Break {#page-break-commands}

Set or remove page breaks after the selection. Each is available only when the selection allows it. See [Page breaks](09-printing.md#page-breaks).

### Edit Formats… {#edit-formats}

Opens the list of format codes. Unavailable in a presentation. See [Format codes](07-formats-and-styles.md#format-codes).

## Format menu {#format-menu}

### Bold, Italic, Underline, and Strikethrough {#emphasis}

Turn the emphasis of the selection on or off (Command-B, Command-I, Command-U; Strikethrough has no shortcut). In a presentation, they change the selected text blocks.

### Font {#font-menu}

Show Fonts opens the Fonts window (Command-T). Family and Size set the font of the selection. In a presentation, only Bold, Italic, Underline, and Strikethrough are available in the Format menu. See [Fonts](07-formats-and-styles.md#fonts).

### Number Format {#number-format-menu}

Sets the number format of the selection. See [Number formats](07-formats-and-styles.md#number-formats).

### Alignment {#alignment-menu}

Smart, Left, Center, or Right. See [Alignment](07-formats-and-styles.md#alignment).

## Presentation menu {#presentation-menu}

### Bring to Front and Send to Back {#bring-send}

Put the selected objects on top of or below the others (Option-Command-], Option-Command-[). Unavailable unless objects are selected.

### Group and Ungroup {#group-objects}

Join the selected objects into one, or split a group (Control-Command-G, Control-Shift-Command-G). Ungroup needs a selected group.

### Show Grid {#show-grid}

Shows or hides the grid on the pages.

### Align to Grid {#align-to-grid}

Makes objects snap to the grid. See [Grid](08-presentations.md#grid).

## Window menu {#window-menu}

### Open in New Window {#open-in-new-window-command}

Opens the view or presentation shown in the window, which is the one selected in the sidebar, in a window of its own. See [Opening a view in another window](06-views.md#open-in-new-window).

## Help menu {#help-menu}

### Functions Reference {#functions-reference}

Opens a window with all functions, their arguments, and what they do. See [Functions](05-functions.md).

### Open Sample Model {#open-sample-model}

Opens a sample model as a new, unsaved document. See [Sample model](13-files.md#sample-model).

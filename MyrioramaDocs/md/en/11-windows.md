<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Windows {#windows}

This chapter lists the parts of Myriorama’s windows, its shortcut menus, and the sheets that open over a model window.

## Model window {#model-window}

A model window has the sidebar on the left, the data pane and the formula pane in the middle (or a presentation), the status bar at the bottom, and the inspector on the right. A new or opened model opens as a tab of the model window in front. Each window remembers the height of its formula pane, whether the formula pane and the inspector are shown, and the part it shows. Unless you turned on Close windows when quitting an application in System Settings, windows come back as you left them when you open Myriorama again. See [Introduction](01-introduction.md#the-model-window).

### Sidebar {#sidebar-list}

The sidebar lists the worksheets with their views under Worksheets, and the presentations under Presentations when the model has any. A worksheet with one view takes a single line, such as `Worksheet1 · View1`; a worksheet with several views has a line you can expand.

- Click a line to show that part in the window.
- Press Return or double-click a line to rename it; press Esc to cancel. On the single line of a worksheet with one view, this renames the worksheet; its shortcut menu has Rename Worksheet and Rename View.
- Press Delete to delete the selected view or presentation. Deleting the only view of a worksheet deletes the worksheet; the last worksheet can’t be deleted. Hotviews and charts that showed a deleted view become pictures. To delete a worksheet with several views, Control-click its line and choose Delete.
- Command-click a view or presentation line to open it in a window of its own. A window icon marks parts open in another window.
- While the sidebar has the keyboard, Edit > Copy copies the view shown and Edit > Paste pastes a copied view as a new worksheet.
- Click + at the bottom of the sidebar to add a worksheet.

See [Worksheets and views](06-views.md#worksheets-and-views).

### Toolbar buttons {#toolbar-buttons}

The toolbar shows icons without labels; hold the pointer over a button to see its name. When the window shows a view:

| Button | Does |
|---|---|
| New Formula | Opens a formula line for the selection, ending in `=` |
| Add Item | Adds an item after the selected one |
| Add Category | Adds a category |
| Group | Groups the selected items |
| Group Summary | Opens the Add Group Summary sheet for the selected group |
| Bold, Italic, Underline | Turn the emphasis of the selection on or off |
| Number Format | Sets the number format of the selection |
| Hide Items | Hides the selected items |
| Show All | Shows all hidden items |
| New View | Adds a copy of the current view |
| Hotview | Makes a hotview of the selection |
| Inspector | Shows or hides the inspector; its help tag reads Show Inspector or Hide Inspector |

When the window shows a presentation:

| Button | Does |
|---|---|
| Select, Line, Oval, Rectangle, Text Block | Choose a tool; Option-click to keep the tool after drawing |
| Bring to Front, Send to Back | Change which objects lie on top |
| Group, Ungroup | Join objects into one, or split a group |
| Bold, Italic, Underline | Change the selected text blocks |
| Inspector | Shows or hides the inspector; its help tag reads Show Inspector or Hide Inspector |

The toolbar can’t be customized.

### Inspector tabs {#inspector-tabs}

The inspector has a fixed width and shows the name of the selection at the top, or Formula and its number while one formula line is selected.

For a view:

- Style — number format, font, colors, lines, and alignment of the selection. See [Formats and styles](07-formats-and-styles.md).
- View — what the view shows. See [View settings](06-views.md#view-settings).
- Formulas — appears instead of Style and View while a formula is selected or typed. See [Model settings](12-settings.md#model-settings).
- Recalc — recalculation and iterations. See [Recalculation](04-formulas.md#recalculation).
- Notes — the note of the view.

For a presentation:

- Style — position, size, lines, colors, shadow, and text of the selected objects. See [Object style](08-presentations.md#object-style).
- Chart — the settings of the selected chart. See [Chart settings](08-presentations.md#chart-settings).
- Page — grid and pages. See [Pages](08-presentations.md#pages).
- Notes — the note of the presentation.

## Shortcut menus {#shortcut-menus}

Control-click an item to see its shortcut menu. If the item is part of the selection, the command acts on the whole selection; otherwise it acts on the item you Control-click. Rename, the commands of category tiles, and the commands of the sidebar always act on that item.

| Where | Commands |
|---|---|
| Cells | Cut, Copy, Paste, Paste Special…, Clear…, New Formula, Mark Formulas, Hide Items, Chart (unavailable when the selection gives no series or more than 23), Number Format |
| Item names | Add Item, Add Item Before, Delete Item (Delete Items, Delete Group), Rename, Create Item Group, Ungroup Items, Add Group Summary…, Collapse Group, Expand Group, Hide Items, Show Items, Sort Items…, New Formula |
| Category tiles | Add Category, Rename, Delete Category, Move to Rows, Move to Columns, Move to Pages, Move Earlier, Move Later |
| Formula lines | Check, Mark Cells, Formula Overlap…, Cut, Copy, Paste, Delete |
| Sidebar, empty part | New Worksheet, New Presentation, Paste |
| Sidebar, view | Open in New Window, New View, Duplicate Worksheet, Rename (Rename Worksheet and Rename View on the single line of a worksheet with one view), Copy, Paste, Delete |
| Sidebar, worksheet | New View, Duplicate Worksheet, Rename, Paste, Delete |
| Sidebar, presentation | Open in New Window, New Presentation, Rename, Delete |

Cells have no shortcut menu while you type a formula, and an empty formula line or a line being edited has none either. The presentation page and its objects have no shortcut menu.

## Sheets {#sheets}

These sheets open over the model window. In each, press Return for the default button and Esc to cancel.

| Sheet | Opens with | See |
|---|---|---|
| Create Items | Create > Items… | [Adding items](03-data.md#adding-items) |
| Add Group Summary | Worksheet > Add Group Summary… | [Group summaries](03-data.md#group-summaries) |
| Clear | Edit > Clear… | [Clearing cells](03-data.md#clearing-cells) |
| Paste Special | Edit > Paste Special… | [Paste Special](03-data.md#paste-special) |
| Data Fill | Worksheet > Data Fill… | [Data Fill](03-data.md#data-fill) |
| Sort Items | Worksheet > Sort Items… | [Sorting items](03-data.md#sorting-items) |
| Formats (Done only, no Cancel) | Worksheet > Edit Formats… | [Format codes](07-formats-and-styles.md#format-codes) |
| Functions | Functions… in the formula bar, while you type a formula | [Using functions](05-functions.md#using-functions) |
| Import Text | File > Import Text… | [Importing text](13-files.md#importing-text) |
| Export Text | File > Export Text… | [Exporting text](13-files.md#exporting-text) |
| Add Hotview, Add Chart | Create > Hotview, Create > Chart, when the model has presentations | [Hotviews](08-presentations.md#hotviews) |
| Paste Special (presentation) | Edit > Paste Special… in a presentation | [Selecting and arranging objects](08-presentations.md#arranging-objects) |

Page Setup and Print use the system’s panels; see [Printing](09-printing.md).

### Functions {#functions-sheet}

The Functions sheet lists all functions with their signatures and categories. Type part of a name in Search to narrow the list. Select a function to read its description below the list, then click Insert, press Return, or double-click the function. The formula gets the function name with placeholders for its arguments; the first one is selected, so you can type over it.

## Functions Reference {#functions-reference-window}

Choose Help > Functions Reference to open a window with all functions. Select All Functions or a category on the left, and type part of a name in Search in the toolbar of the window to narrow the list. Select a function to see its signature, category, and description on the right. When no function matches, the list says No functions match the search.

## About Myriorama {#about-window}

Choose Myriorama > About Myriorama to see the version. Press Esc, click the close button, or click another window of Myriorama to close it.

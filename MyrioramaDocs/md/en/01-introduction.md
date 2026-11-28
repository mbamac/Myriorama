<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Introduction {#introduction}

Myriorama stores your work in a model: one document with the extension `.myriorama`. A model holds one or more worksheets with your data and formulas, the views that show each worksheet, and presentations. To start, choose File > New. To explore a finished model, choose Help > Open Sample Model.

A new model has one worksheet, `Worksheet1`, with one view, `View1`, and one empty line in the formula pane. The worksheet has two categories: `Category A` in the rows, with the item `Item A1`, and `Category B` in the columns, with the item `Item B1`. Rename them and add items to build your table. See [Concepts](02-concepts.md) for what these terms mean.

![A model window with the sidebar on the left, the data pane and the formula pane in the middle, and the inspector on the right](images/01-model-window.png)

## The model window {#the-model-window}

Each open model has its own window; when you open several models, they open as tabs of one window. The title of the window is the name of the file; below it is the part of the model the window shows, such as `Worksheet1 · View1`, or the name of a presentation.

### Sidebar {#sidebar}

The sidebar on the left lists the parts of the model. Under Worksheets, a worksheet with one view takes one line, such as `Worksheet1 · View1`; a worksheet with several views has a line you can expand to see the views. Under Presentations are the presentations of the model, when there are any. Click a line to show that view or presentation in the window. To show or hide the sidebar, click the sidebar button at the left of the toolbar. See [Sidebar](11-windows.md#sidebar-list) for more.

### Data pane {#data-pane}

The data pane shows the current view as a table. Item names of the row categories run down the left side, item names of the column categories run along the top, and the cells hold the data. Category tiles show which category is in the rows, in the columns, and in the pages. See [Working with data](03-data.md) and [Views](06-views.md).

### Formula pane {#formula-pane}

The formula pane, below the data pane, lists the formulas of the worksheet, one per line. The number of a line is the priority of the formula. To show or hide the pane, choose View > Show Formula Pane or View > Hide Formula Pane. Drag the divider above the pane to change its height; double-click the divider to collapse or restore the pane. See [Formulas](04-formulas.md).

### Status bar {#status-bar}

The status bar at the bottom of the window shows, from left to right:

- The name of the selection.
- When the window shows a view, the font and number format of the selection, as pop-up menus that change them.
- The result of the last action, such as a warning. When the action can be undone, an Undo button appears next to the message.
- A circular-arrows button when cells depend on each other; click it to go to the formula that causes it.
- A warning triangle when some formulas have errors or warnings; click it to go to the first one.
- The Formula Overlap button when the selected formula shares cells with other formulas.
- The Calc button, which recalculates the model. When the model is recalculated manually and the results are out of date, the button is highlighted.

### Toolbar {#toolbar}

The toolbar holds the commands you use most, as icons; hold the pointer over a button to see its name. When the window shows a view, the toolbar has New Formula, Add Item, Add Category, Group, Group Summary, Bold, Italic, Underline, Number Format, Hide Items, Show All, New View, Hotview, and Inspector. When the window shows a presentation, the toolbar has the drawing tools and the commands for objects. See [Toolbar](11-windows.md#toolbar-buttons).

### Inspector {#inspector}

The inspector, on the right side of the window, shows the settings of the selection. Click Inspector in the toolbar or choose View > Show Inspector to show it. For a view, the inspector has the Style, View, Recalc, and Notes tabs; when formulas are selected or you are typing a formula, it has the Formulas, Recalc, and Notes tabs instead. For a presentation, it has the Style, Chart, Page, and Notes tabs. See [Inspector](11-windows.md#inspector-tabs).

## Undo {#undo}

You can undo changes to the contents and settings of a model. Choose Edit > Undo; the menu names the change, such as Undo Add Item. Selecting, going to another page, showing another part of the model, showing or hiding panes, and recalculating aren’t changes you undo.

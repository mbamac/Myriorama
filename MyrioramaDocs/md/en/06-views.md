<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Views {#views}

A view arranges the data of a worksheet. Each worksheet has one or more views; all views of a worksheet show the same data and formulas, arranged in different ways.

## Worksheets and views {#worksheets-and-views}

The sidebar lists the worksheets and their views. A worksheet with one view appears as a single line, such as `Worksheet1 · View1`; a worksheet with more views appears as a line you can expand. Click a view to show it in the window.

- To add a worksheet, choose Create > Worksheet, click + at the bottom of the sidebar, or Control-click an empty part of the sidebar and choose New Worksheet. The new worksheet appears in the window.
- To add a view, choose Create > View or click New View in the toolbar. The new view is a copy of the view shown, without its note, and appears in the window. You can also Control-click a view or a worksheet in the sidebar and choose New View. A worksheet can have up to 16 views.
- To rename a worksheet or a view, select it in the sidebar and press Return, or double-click it, or Control-click it and choose Rename. Type the name and press Return; press Esc to cancel. On the single line of a worksheet with one view, Return and double-click rename the worksheet; Control-click the line and choose Rename Worksheet or Rename View. Worksheet and presentation names must be unique in the model, ignoring case; view names must be unique only within their worksheet. When a name is taken, the status bar says so and the name stays open for editing.
- To duplicate a worksheet with its data, formulas, views, and styles, Control-click it and choose Duplicate Worksheet. The copy is named after the original, such as `Sales Copy`.
- To delete a view, select it in the sidebar and press Delete, or Control-click it and choose Delete. Deleting the only view of a worksheet deletes the worksheet. To delete a worksheet with all its views, Control-click its line and choose Delete. A model always keeps at least one worksheet.

To copy a view to a new worksheet, select the view in the sidebar, choose Edit > Copy, and then choose Edit > Paste. The new worksheet holds the data and formulas of the original with the copied view; it gets the next free name, such as `Worksheet2`, and its view is named `View1`. You can paste the view into another model too; formulas that refer to worksheets the other model doesn’t have show errors.

When you delete a view or a worksheet, hotviews and charts that show it become pictures. See [Hotviews](08-presentations.md#hotviews).

## Rows, columns, and pages {#rows-columns-and-pages}

A view places each category of the worksheet in one of three areas: rows, columns, or pages. Each category is shown as a tile: tiles of the pages and columns above the table, tiles of the rows below it. An area holds up to four categories; when an area holds more than one, the outer category comes first and the inner categories repeat under each of its items.

To rearrange the view:

- Drag a category tile to another area, or to another place in its area.
- Control-click a tile and choose Move to Rows, Move to Columns, or Move to Pages, which moves it to the end of that area.
- Control-click a tile and choose Move Earlier or Move Later to move it outward or inward within its area.

Moving a tile into a full area is refused. Rearranging changes only the current view. Data, formulas, and the other views stay the same.

## Pages {#pages}

A category in the pages area shows one item at a time. Next to its tile are:

- A pop-up menu with the items of the category, to choose the page to show. It appears when Page item names is on in the view settings.
- The previous and next buttons, to go to the item before or after. They stop at the first and last item.

While the data pane has the keyboard, you can also press Option-Command-Left Arrow or Option-Command-Right Arrow to go to the previous or next page of the selected page tile, or of the first page category.

## View settings {#view-settings}

Click View in the inspector to change what the current view shows. Under In this view, show, you can turn on or off:

| Setting | Shows | Default |
|---|---|---|
| Row item names | The names of the row items | On |
| Column item names | The names of the column items | On |
| Page item names | The pop-up menu of each page category | On |
| Item markers | Markers where items are hidden and groups are collapsed | On |
| Item grid lines | Lines between item names | On |
| Cell grid lines | Thin lines between cells; lines set by styles stay | On |
| Worksheet grid | The grid outside the table, when Show worksheet grid is also on in Settings (off by default) | On |
| Category tiles | The category tiles and the page controls next to them | On |
| Page breaks | Lines where printed pages break | Off |

Further settings:

- Row item layout — Block shows one column of names for each row category, with outer names spanning the inner ones. Outline shows one column, with each outer name on a line of its own above the indented names inside it.
- Apply styles to all views — when on, the view shows the styles of the worksheet, shared by all views. When off, the view gets its own copy of the styles, which you can change without changing other views. Turning it on again drops the view’s own styles. See [Formats and styles](07-formats-and-styles.md).
- Auto-mark calculating formulas — when on, selecting cells marks the formulas that calculate them. See [Marking cells](04-formulas.md#marking-cells).

You can undo changes to view settings.

## Notes {#notes}

Each view has a note. Click Notes in the inspector and type. The note is kept when you click outside the field or show another part, and is saved with the model. A note can have up to 30,000 characters.

## Opening a view in another window {#open-in-new-window}

To work with two parts of a model side by side, select a view or a presentation in the sidebar and choose Window > Open in New Window, or Command-click it in the sidebar, or Control-click it and choose Open in New Window. The part opens in a window of its own. In the sidebar, a window icon marks parts open in another window. Changes in either window go to the same model, and Edit > Undo in either window undoes them. The extra window closes when you close the model.

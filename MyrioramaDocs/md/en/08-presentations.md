<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Presentations {#presentations}

A presentation is a set of pages on which you arrange drawings, text, pictures, and live tables and charts of your views. Presentations are listed in the sidebar under Presentations; click one to show it in the window. The pages are always light, in both light and dark appearance.

![A presentation page with a title text block, a hotview of Europe totals, a note text block with an arrow pointing at the hotview, and a grouped oval and rectangle](images/08-presentation.png)

## Creating a presentation {#creating-a-presentation}

Choose Create > Presentation, or Control-click an empty part of the sidebar and choose New Presentation. The new, empty presentation appears in the window. Creating a hotview or a chart in a model without presentations also creates one.

To rename a presentation, select it in the sidebar and press Return, double-click it, or Control-click it and choose Rename. To delete it, select it and press Delete, or Control-click it and choose Delete.

## Drawing {#drawing}

The toolbar of a presentation has the tools Select, Line, Oval, Rectangle, and Text Block. The same shapes are in Create > Draw.

1. Click a tool.
2. Drag on the page to draw the object. A click without dragging draws an object of the default size.

After drawing, the Select tool comes back. To draw several objects with one tool, Option-click the tool. With a tool chosen, press Return to put an object of the default size near the top-left corner of the page. Press Esc to go back to the Select tool.

### Text blocks {#text-blocks}

Draw a text block and type. To change the text later, double-click the block, or select it and press Return or F2. Click outside the block to finish; press Esc to go back to the text before editing. A text block left empty is deleted. Bold, Italic, and Underline in the toolbar, and Strikethrough in the Format menu, change the selected text blocks. A text block keeps the size you drew; it doesn’t grow with its text.

## Selecting and arranging objects {#arranging-objects}

- Click an object to select it; Shift-click to add an object to the selection or remove it. Drag on an empty part of the page to select the objects inside the rectangle. Press Command-A to select all objects, and Tab or Shift-Tab to select the next or previous object.
- Drag selected objects to move them, or press the arrow keys to move them by 1 point; with Shift, by 10 points. To resize an object, select only that object and drag one of its handles.
- Press Delete to delete the selected objects.
- Choose Presentation > Bring to Front or Presentation > Send to Back, or click them in the toolbar, to change which objects lie on top.
- Choose Presentation > Group to join the selected objects into one; choose Presentation > Ungroup to split a group.

Cut, Copy, and Paste work on objects. Objects pasted where they came from move down and to the right. To paste a picture or text from another app, choose Edit > Paste; to choose between Picture and Text, choose Edit > Paste Special….

### Grid {#grid}

Choose Presentation > Show Grid to show a grid on the pages, and Presentation > Align to Grid to make objects snap to it while you draw, drag, and resize them. Moving objects with the arrow keys ignores the grid. Set the grid spacing in the Page tab of the inspector.

## Object style {#object-style}

Select objects and open the Style tab of the inspector:

- Position and Size — X, Y, Width, and Height.
- Lines — Line style and Line color; for lines, Arrows: None, At End, or At Both Ends.
- Colors — Fill color, for all objects but lines.
- Shadow — None, Small, or Large.
- Text — for text blocks: Family, Size, emphasis, Text color, and Alignment Left, Center, or Right.

## Pages {#pages}

Open the Page tab of the inspector to set:

- Grid — Grid width and Grid height, from 1 to 72 points; Show grid; and Align objects to grid.
- Pages — Horizontal pages and Vertical pages, from 1 to 10 each, and Show page breaks.

The size of a page follows Page Setup. See [Page Setup](09-printing.md#page-setup).

## Notes {#notes}

Each presentation has a note. Click Notes in the inspector and type.

## Hotviews {#hotviews}

A hotview shows a view, or part of it, in a presentation, and changes when the data changes.

1. In a view, select what to show: the whole table, a block of cells, or item names. With nothing particular selected, the hotview shows the whole view.
2. Choose Create > Hotview, or click Hotview in the toolbar.
3. If the model already has presentations, choose the presentation in Add to, or New presentation, and click Add.

The hotview appears in the presentation, selected. Double-click a hotview to go to its view with its region selected. When you delete the view or its worksheet, the hotview becomes a picture of its last look; the status bar says Hotviews and charts of the deleted view became pictures.

## Charts {#charts}

A chart draws the data of a view in a presentation and follows the data.

![A presentation with three charts: a selected bar chart of travel hours, a pie chart of this year by travel, and an HLCO chart of prices; the Chart tab of the inspector shows the settings of the bar chart](images/08-charts.png)

1. In a view, select the cells or item names to chart. Each row or column becomes a series.
2. Choose Create > Chart, or Control-click a cell and choose Chart. Both are unavailable when the selection would give no series or more than 23 series.
3. If the model already has presentations, choose the presentation in Add to, or New presentation, and click Add.

The chart appears in the presentation, selected. Create > Chart isn’t available when the selection would give no series or more than 23 series. When you delete the view or its worksheet, the chart becomes a picture of its last look.

### Chart settings {#chart-settings}

Select one chart and open the Chart tab of the inspector:

- Type — Bar, Stacked Bar, Horizontal Bar, Horizontal Stacked Bar, Line, Area, Mixed, Pie, Scatter, or HLCO. Scale to 100% is available for stacked types. A scatter chart needs two series.
- Assign series — By row or By column.
- Titles — Title, X-axis title, and Y-axis title.
- Legend — Show legend and Legend position. For pie charts, Pie labels shows Percent or Value.
- Y axis — Automatic, or your own Minimum, Maximum, and Step; and the Number format of the values. For pie charts, only Number format is available; it sets how Value labels are shown.
- Series (Slices for pie charts) — choose a series or a slice, then set its Label, Color, and Visible; for mixed charts, Mixed type Bar, Line, or Area; for Bar, Stacked Bar, Line, Area, and Mixed charts, Plot against 2nd Y-axis; for pie charts, Exploded.

To change the title of a chart, double-click it on the page, or select the chart and press Return; Return also adds a title to a chart without one. Double-click a label in the legend to change it. Double-click elsewhere in the chart to go to its view.

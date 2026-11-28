<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 5: A presentation with a chart {#tutorial-sales-presentation}

A presentation puts live charts, tables, and text on pages that you can print. In this lesson you make a one-page report with a chart of the revenue, a table, and a title. Start with the model Sales from [Views and pivoting](22-tutorial-sales-views.md), with the view Revenue shown.

## Create a chart {#sales-create-chart}

A chart draws the selected cells of a view: each row becomes a series.

1. Make sure the pop-up menu next to the tile Measure reads Revenue.
2. Click the cell where Cocoa and Q1 meet, then Shift-click the cell where Tea and Q4 meet. 12 cells are selected: three products by four quarters.
3. Choose Create > Chart.

The model had no presentation yet, so Myriorama creates one, Presentation1, and shows it in the window. The chart is a bar chart titled Revenue, after its view, with one series for each product and the quarters along the bottom. It’s selected, at the top-left corner of the page, and the Presentations section of the sidebar lists Presentation1.

## Make room at the top {#sales-move-chart}

Move the chart down to leave room for a title above it.

1. With the chart selected, press Shift-Down Arrow six times. Each press moves the chart 10 points down.

## Name the presentation {#sales-name-presentation}

1. In the sidebar, select Presentation1 and press Return. A field for the name opens.
2. Press Command-A, type `Report`, and press Return.

The Presentations section of the sidebar now lists Report.

## Change the chart title {#sales-chart-title}

1. Click the chart to select it, then press Return. A field with the title Revenue opens in the chart.
2. Press Command-A, type `Revenue by quarter`, and press Return.

The chart now shows the title Revenue by quarter.

## Change the chart type {#sales-chart-type}

1. With the chart selected, choose View > Show Inspector if the inspector isn’t shown.
2. Click Chart at the top of the inspector.
3. In Type, click Line. The chart now draws one line for each product.
4. In Type, click Bar.

The chart shows bars again.

## Add a table {#sales-hotview}

A hotview shows a view, or a part of it, in a presentation, and changes when the data changes.

1. In the sidebar, click Revenue under Sales.
2. Click the empty box at the top-left corner of the table. All cells are selected.
3. Choose Create > Hotview.
4. In the Add Hotview sheet, choose Report in Add to, and click Add. The window shows the presentation Report again, with the hotview selected at the top-left corner of the page, on top of the chart.
5. Drag the hotview to an empty part of the page, below the chart.

The page now has the chart and, below it, the table of revenue.

## Add a title text block {#sales-text-block}

1. Click Text Block in the toolbar.
2. Drag across the empty space above the chart to draw a wide block.
3. Type `Sales report` and click an empty part of the page.

The page shows the text Sales report above the chart.

## See the presentation follow the data {#sales-live}

Charts and hotviews show the current data of their view.

1. In the sidebar, click By product under Sales.
2. Click the cell where Coffee, Units, and Q1 meet, type `1300`, and press Return. The Coffee revenue in Q1 becomes 5850.
3. In the sidebar, click Report.

In the Coffee series of the chart, the Q1 bar is now higher, and the hotview shows 5850.

The report is ready. In the next lesson, [Printing a report](24-tutorial-sales-printing.md), you print the view and the presentation.

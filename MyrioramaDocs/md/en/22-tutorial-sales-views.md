<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 4: Views and pivoting {#tutorial-sales-views}

A view is one arrangement of the data of a worksheet. In this lesson you keep the full table in one view and make a second view that shows only the revenue. Start with the model Sales from [Groups and summaries](21-tutorial-sales-groups.md).

## Make a second view {#sales-second-view}

A new view starts as a copy of the view shown.

1. Choose Create > View. A copy of the view, View2, appears in the window. In the sidebar, the line of Sales now has the views View1 and View2 below it.
2. In the sidebar, select View1 and press Return. A field for the name opens.
3. Press Command-A, type `By product`, and press Return.
4. Select View2 and press Return.
5. Press Command-A, type `Revenue`, and press Return.

The sidebar now lists the views By product and Revenue under Sales, and the window shows Revenue.

## Show one measure at a time {#sales-measure-pages}

1. Control-click the tile Measure and choose Move to Pages. The table now has one row for each product, and the pop-up menu next to the tile Measure reads Units.
2. Choose Revenue from the pop-up menu next to the tile Measure.

The table shows the revenue of each product in each quarter and the yearly total.

## Hide a product {#sales-hide-item}

Hiding removes items from a view, not from the model.

1. Click the row name Cocoa.
2. Choose Worksheet > Hide Items. The Cocoa row disappears from this view, and a marker shows where it was. Formulas still calculate it, and the view By product still shows it.
3. Choose Worksheet > Show All.

The Cocoa row comes back.

## Sort the products {#sales-sort}

Sorting changes the order of items in all views.

1. Click the row name Coffee, then Shift-click the row name Cocoa. The three products are selected.
2. Choose Worksheet > Sort Items….
3. In Sort by, select Item names. Order is already Ascending.
4. Click Sort.

The rows now read Cocoa, Coffee, and Tea.

## Write a note {#sales-note}

Each view has a note for your comments.

1. Choose View > Show Inspector.
2. Click Notes at the top of the inspector.
3. Click the note field and type `Revenue by product, before tax.`
4. Click a cell of the table.

The note is kept with the view Revenue.

## Switch between views {#sales-switch-views}

1. In the sidebar, click By product. The window shows the full table again, with all three measures in the rows. The products are in the new order, Cocoa, Coffee, and Tea, because sorting changes every view. The note of the view Revenue isn’t shown here; each view has its own.
2. Click Revenue in the sidebar.

The window shows the revenue view again.

The model now has two views of the same data. In the next lesson, [A presentation with a chart](23-tutorial-sales-presentation.md), you put the revenue on a page.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 1: Building the sales model {#tutorial-sales-model}

In this tutorial you build a sales report for a small shop that sells coffee, tea, and cocoa. You record how many units of each product it sold in each quarter and at what price, let a formula calculate the revenue, and present the results in a chart. This lesson builds the empty model with three categories: Product, Quarter, and Measure.

## Create the model {#sales-create-model}

Start with a new, empty model.

1. Choose File > New.

A new document opens with one row, Item A1, in the category Category A, and one column, Item B1, in the category Category B.

## Name the products {#sales-products}

The first category holds the products the shop sells.

1. Click the tile Category A, type `Product`, and press Return.
2. Click the row name Item A1, type `Coffee`, and press Return.
3. Press Return. A new row appears below Coffee, with its name selected.
4. Type `Tea` and press Return.
5. Press Return, type `Cocoa`, and press Return.

The rows now read Coffee, Tea, and Cocoa.

## Name the quarters {#sales-quarters}

The second category holds the four quarters of the year.

1. Click the tile Category B, type `Quarter`, and press Return.
2. Click the column name Item B1, type `Q1`, and press Return.
3. Choose Create > Items…, replace the number in Number of items to create with `3`, and click Create.

The columns now read Q1, Q2, Q3, and Q4: new items continue the series of the selected name.

## Add the measures {#sales-measures}

A third category, Measure, holds what you record about each product: units sold, price, and revenue.

1. Click any cell of the table, so that no category tile is selected.
2. Choose Create > Category. A new category appears at the end of the rows, with its name selected.
3. Type `Measure` and press Return.
4. Click any row name Item C1, type `Units`, and press Return.
5. Press Return, type `Price`, and press Return.
6. Press Return, type `Revenue`, and press Return.

Each product now has three rows: Units, Price, and Revenue. The table has nine rows and four columns, 36 cells in all.

## Name the worksheet {#sales-worksheet-name}

The sidebar lists the worksheets and views of the model. A worksheet with one view takes one line, which shows both names.

1. In the sidebar, select the line Worksheet1 · View1.
2. Press Return. A field for the name opens.
3. Press Command-A, type `Sales`, and press Return.

The line now reads Sales · View1.

## Save the model {#sales-save}

Save the model under a name of your own.

1. Choose File > Save.
2. Enter `Sales` in the Save As field, choose a folder, and click Save.

The window title now reads Sales. The empty model is ready. In the next lesson, [Formulas on items](20-tutorial-sales-formulas.md), you enter the sales and let a formula calculate the revenue.

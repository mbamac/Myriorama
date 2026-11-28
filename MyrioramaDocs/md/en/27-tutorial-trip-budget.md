<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Trip 3: A budget on another worksheet {#tutorial-trip-budget}

A model can hold several worksheets, and formulas can use the cells of another worksheet. In this lesson you add a worksheet with your planned budget and compare it with what the trip cost. Start with the model Trip from [Adding days](26-tutorial-trip-days.md).

## Add a worksheet {#trip-add-worksheet}

1. Choose Create > Worksheet. A new worksheet appears in the window, with a row named Item A1 and a column named Item B1, and the sidebar lists it as a line that starts with Worksheet2.
2. In the sidebar, click the line that starts with Worksheet2 and press Return. A field for the name opens.
3. Press Command-A, type `Budget`, and press Return.

The sidebar now lists the worksheets Trip and Budget.

## Name the rows {#trip-budget-rows}

Formulas match the categories of two worksheets by name, and their items by position. The rows of the budget therefore use the category name Expense and the same items, in the same order, as the worksheet Trip.

1. Click the tile Category A, type `Expense`, and press Return.
2. Click the row name Item A1, type `Hotel`, and press Return.
3. Press Return, type `Meals`, and press Return.
4. Press Return, type `Transport`, and press Return.
5. Press Return, type `Museums`, and press Return.

## Name the columns {#trip-budget-columns}

1. Click the tile Category B, type `Plan`, and press Return.
2. Click the column name Item B1, type `Planned`, and press Return.
3. Press Return, type `Spent`, and press Return.
4. Press Return, type `Left`, and press Return.

The budget has four rows, Hotel to Museums, and three columns: Planned, Spent, and Left.

## Enter the plan {#trip-planned}

1. Click the cell where Hotel and Planned meet.
2. Type `700` and press Down Arrow. The cell below is selected.
3. Type `300`, press Down Arrow, type `150`, press Down Arrow, type `100`, and press Return.

## Use the other worksheet {#trip-spent}

To use the cells of another worksheet, write its name followed by two colons. Inside a function, the worksheet name goes inside the parentheses.

1. Click the column name Spent.
2. Type `=`. The formula pane shows `Spent = `.
3. Type `SUM(Trip::Day)` and press Return.

For each expense, the formula adds up all days of that expense in the worksheet Trip: the category Expense is in both worksheets, so each row takes the expense in the same place in Trip, and `Day` stands for all its days. The Spent column shows 520, 285, 180, and 90.

## Calculate what’s left {#trip-left}

1. Click the column name Left.
2. Type `=`. The formula pane shows `Left = `.
3. Type `Planned - Spent` and press Return.

The Left column shows 180, 15, -30, and 10. Transport cost 30 more than planned.

The formula pane shows the formulas of the worksheet shown in the window: the worksheet Budget has its own formulas, and Trip keeps its two. In the next lesson, [Exporting and sharing](28-tutorial-trip-export.md), you work with both worksheets side by side and export the budget.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 3: Groups and summaries {#tutorial-sales-groups}

In this lesson you group the four quarters into a year, add a yearly total, and decide which formula calculates a cell when two formulas want the same one. Start with the model Sales from [Formulas on items](20-tutorial-sales-formulas.md).

## Group the quarters {#sales-group-year}

**Note:** If Automatic group summary in Myriorama > Settings… is set to anything but None, set it to None before you start, or skip steps 4 and 5 if it’s set to Total.

1. Click the column name Q1, then Shift-click the column name Q4. The four columns are selected.
2. Choose Create > Item Group. A new group name appears above the four columns, selected for typing.
3. Type `Year` and press Return.
4. Choose Worksheet > Add Group Summary….
5. Check that Summary is Total, then click Add.

A new column, Total, appears after Q4, and the formula pane has a second formula: `Year.Total = GROUPSUM(Year)`.

## Read the totals {#sales-read-totals}

The Total column adds up the four quarters of every row. In the table below, the Total cells of each product are shown side by side:

| Product | Units | Price | Revenue |
|---|---:|---:|---:|
| Coffee | 5150 | 18 | 23175 |
| Tea | 3410 | 12.8 | 10912 |
| Cocoa | 1910 | 15.2 | 7258 |

The units and the revenue are right, but a sum of four prices means nothing. You fix it in the next section.

The revenue total is right because two formulas calculate the cells where Revenue and Total meet: `Revenue = Units * Price` (line 1) and `Year.Total = GROUPSUM(Year)` (line 2). When formulas overlap, the one with the higher line number wins, so these cells add up the revenue of the quarters.

## Calculate the average price {#sales-average-price}

The yearly price of a product is its revenue divided by its units. A formula for the Price cells of the Total column says so.

1. Click the empty last line of the formula pane.
2. Type `Price:Total = Revenue / Units` and press Return.

The colon joins names of different categories, so `Price:Total` names the cells where Price and Total meet. The new formula is line 3, so it wins over line 2 in those cells. The Total column now shows the prices 4.5, 3.2, and 3.8.

## See the overlap {#sales-overlap}

When formulas overlap, their lines say so.

1. Look at the formula pane: line 1 says Overlapped by formula 2, line 2 says Overlaps formula 1 and Overlapped by formula 3, and line 3 says Overlaps formula 2.
2. Click line 3 to select it, then click Formula Overlap in the status bar.

A popover lists line 3 and the formulas that share cells with it. Dragging the handle of line 3 up or down would change its priority; press Esc to close the popover without changes.

## Collapse the year {#sales-collapse}

A group with a summary can be shown as its summary alone.

1. Click the column name Year.
2. Choose Worksheet > Collapse Group. Only the Total column remains under Year, and a marker shows that the group is collapsed.
3. Choose Worksheet > Expand Group.

The quarters come back.

The model now has yearly totals. In the next lesson, [Views and pivoting](22-tutorial-sales-views.md), you make a second view of the same data.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 2: Formulas on items {#tutorial-sales-formulas}

In this lesson you enter the units sold and the prices, then write one formula that calculates the revenue of every product in every quarter. Start with the model Sales from [Building the sales model](19-tutorial-sales-model.md).

## Enter the units sold {#sales-units}

Type the units sold, one product at a time.

1. Click the cell where Coffee, Units, and Q1 meet.
2. Type `1200` and press Tab. The cell for Q2 is selected.
3. Type `1350`, press Tab, type `1100`, press Tab, type `1500`, and press Return.
4. Click the cell where Tea, Units, and Q1 meet, and enter `800`, `760`, `900`, and `950` in the same way, pressing Tab between them and Return after the last.
5. Click the cell where Cocoa, Units, and Q1 meet, and enter `400`, `380`, `520`, and `610` the same way.

| Product | Q1 | Q2 | Q3 | Q4 |
|---|---:|---:|---:|---:|
| Coffee | 1200 | 1350 | 1100 | 1500 |
| Tea | 800 | 760 | 900 | 950 |
| Cocoa | 400 | 380 | 520 | 610 |

## Enter the prices {#sales-prices}

Each product keeps its price all year.

1. Click the cell where Coffee, Price, and Q1 meet, then Shift-click the cell where Coffee, Price, and Q4 meet.
2. Choose Worksheet > Data Fill…, enter `4.5` in Start and `0` in Step, and click the Fill button.
3. In the same way, fill the Price cells of Tea with `3.2` and those of Cocoa with `3.8`.

**Note:** Enter numbers as your region writes them. In a region that uses a decimal comma, enter `4,5` instead of `4.5`.

The Revenue rows are still empty.

## Write the formula {#sales-revenue-formula}

In Myriorama, a formula uses the names of items, not cell addresses. One formula calculates all Revenue cells.

1. Click any row name Revenue.
2. Type `=`. A new line opens in the formula pane below the table and reads `Revenue = `.
3. Type `Units * Price` and press Return.

The Revenue rows now show the revenue of each product in each quarter, such as 5400 for Coffee in Q1. The formula line shows a checkmark in a circle: the formula is Checked. Change a number of units, and the revenue follows at once.

| Product | Q1 | Q2 | Q3 | Q4 |
|---|---:|---:|---:|---:|
| Coffee | 5400 | 6075 | 4950 | 6750 |
| Tea | 2560 | 2432 | 2880 | 3040 |
| Cocoa | 1520 | 1444 | 1976 | 2318 |

**Tip:** Instead of typing names, you can point at them. While a formula line is open, click a row name, such as Units, to insert it at the insertion point.

## See which cells a formula calculates {#sales-mark-cells}

Marking shows the cells a formula calculates.

1. Look at the table. The formula line is still selected, so the Revenue cells are marked in the marking color, green by default. If they aren’t, click the formula line `Revenue = Units * Price` in the formula pane.
2. Click a Units cell.

The marking disappears, because no formula is selected.

## Make a mistake {#sales-formula-error}

Myriorama checks each formula and says what’s wrong with it.

1. Double-click the formula line. The insertion point goes to the end of the formula.
2. Press Delete five times to remove `Price`.
3. Type `Prise` and press Return.

The line now shows a red error icon, and the message below it reads Nothing in this worksheet is named “Prise”. Did you mean “Price”? The Revenue cells are empty, because a formula with an error doesn’t calculate.

## Fix the mistake {#sales-formula-fix}

1. Double-click the formula line.
2. Press Delete five times, type `Price`, and press Return.

The formula is Checked again, and the revenue comes back.

The model now calculates its revenue. In the next lesson, [Groups and summaries](21-tutorial-sales-groups.md), you add a yearly total.

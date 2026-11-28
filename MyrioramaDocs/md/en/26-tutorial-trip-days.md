<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Trip 2: Adding days {#tutorial-trip-days}

In this lesson the trip gets two more days, a daily total, and a running total of what you spent so far. Start with the model Trip from [Importing a CSV file](25-tutorial-trip-import.md): five days, from 5/4/26 to 5/8/26, in the rows, and Hotel, Meals, Transport, and Museums in the columns.

**Note:** This tutorial assumes the United States date order, month first, as set in System Settings > General > Language & Region. In a region that writes the day first, the dates you enter and the names Data Fill gives differ from those shown here.

## Add two days {#trip-add-days}

New items continue the series of the selected name, but a date isn’t a series Myriorama knows: after `5/8/26` it adds `5/8/27`, the next number at the end. Data Fill then gives the new items the right dates.

1. Click the row name 5/8/26.
2. Choose Create > Items…, replace the number in Number of items to create with `2`, and click Create. Two rows, 5/8/27 and 5/8/28, appear below 5/8/26, and they are selected.
3. Choose Edit > Select Item Names, so that Data Fill fills the names, not the cells.
4. Choose Worksheet > Data Fill….
5. Enter `5/9/26` in Start and `1` in Step, and choose By days for Step type.
6. Click the Fill button.

The new rows now read 5/9/2026 and 5/10/2026.

## Enter the costs of the new days {#trip-new-costs}

1. Click the cell where 5/9/2026 and Meals meet, and type `35`. Press Tab twice, type `20`, and press Return.
2. Click the cell where 5/10/2026 and Meals meet, and type `25`. Press Tab, type `40`, and press Return.

On 5/9/2026 you spent 35 on meals and 20 on museums; on 5/10/2026, 25 on meals and 40 on transport.

## Add a daily total {#trip-daily-total}

A formula with a range adds up the expenses of each day.

1. Click the column name Museums and press Return. A new column appears after Museums, with its name selected.
2. Type `Total` and press Return.
3. Type `=`. A new line opens in the formula pane and reads `Total = `.
4. Type `SUM(Hotel .. Museums)` and press Return.

Two periods join the first and the last item of a range. The Total column shows 230, 215, 235, 185, 90, 55, and 65.

## Add a running total {#trip-running-total}

A running total adds each day’s total to the running total of the day before. Positions in brackets, such as `[PREV]`, name items by their place in a category.

1. Click the column name Total and press Return.
2. Type `Running` and press Return.
3. Click the empty last line of the formula pane.
4. Type `Running:Day[THIS] = Running:Day[PREV] + Total:Day[THIS]` and press Return.

`Day[THIS]` is the day of the cell being calculated, and `Day[PREV]` the day before it. The first day has no day before it, so its running total is its own total. The Running column shows 230, 445, 680, 865, 955, 1010, and 1075: the whole trip cost 1075.

The model now has seven days with their totals. In the next lesson, [A budget on another worksheet](27-tutorial-trip-budget.md), you compare the costs with a plan.

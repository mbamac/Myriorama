<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Budget 2: Entering numbers {#tutorial-budget-data}

In this lesson you fill in the budget, add a monthly total, and show the amounts as money. Start with the model Budget from [Your first model](16-tutorial-budget-first-model.md): four rows (Rent, Food, Transport, Fun) and six columns (Jan to Jun).

## Fill a row with one value {#budget-fill-rent}

Rent is the same every month. Data Fill enters it in all six cells at once.

1. Click the cell where Rent and Jan meet.
2. Shift-click the cell where Rent and Jun meet. The six cells of the Rent row are selected.
3. Choose Worksheet > Data Fill….
4. Enter `1200` in Start and `0` in Step. Leave End empty.
5. Check that Step type is Linear, then click the Fill button.

Every cell of the Rent row now shows 1200.


Fill the Transport row the same way:

1. Select the six cells of the Transport row, from Jan to Jun.
2. Choose Worksheet > Data Fill…, enter `120` in Start and `0` in Step, and click the Fill button.

Every cell of the Transport row now shows 120.

## Fill a row with a series {#budget-fill-food}

Food costs a little more each month. A step of 10 adds 10 from one month to the next.

1. Select the six cells of the Food row, from Jan to Jun.
2. Choose Worksheet > Data Fill….
3. Enter `450` in Start and `10` in Step, and click the Fill button.

The Food row now shows 450, 460, 470, 480, 490, and 500.

## Type values {#budget-type-fun}

Fun changes from month to month, so type the values in.

1. Click the cell where Fun and Jan meet.
2. Type `200` and press Tab. The next cell, Fun and Feb, is selected.
3. Type `150` and press Tab.
4. Type `250`, `180`, and `220` in the same way, pressing Tab after each.
5. Type `300` and press Return.

The Fun row now shows 200, 150, 250, 180, 220, and 300.

## Add a total {#budget-total}

Group the four expenses and give the group a total.

**Note:** If Automatic group summary in Myriorama > Settings… is set to anything but None, a new group gets that summary as soon as you create it. In that case set it to None before you start, or skip steps 4 and 5 if it’s set to Total.

1. Click the row name Rent, then Shift-click the row name Fun. The four rows are selected.
2. Choose Create > Item Group. A new group name appears next to the four rows, selected for typing.
3. Type `Spending` and press Return.
4. Choose Worksheet > Add Group Summary….
5. Check that Summary is Total, then click Add.

A new row, Total, appears below Fun. The formula pane below the table shows the formula `Spending.Total = GROUPSUM(Spending)`.

The Total row shows 1970, 1930, 2040, 1980, 2030, and 2120. Change any number in the table, and the total follows.

## Show the amounts as money {#budget-currency}

A number format changes how values look, not the values themselves.

1. Click the empty box at the top-left corner of the table, where the row names and the column names meet. All cells are selected.
2. Choose Format > Number Format > Currency.
3. Choose Format > Number Format > Thousands separator.

The cells now show amounts in the currency of your region, with two decimal places and thousands separators, such as $1,200.00.

## Undo a change {#budget-undo}

Changes to the model can be taken back.

1. Choose Edit > Undo Change Format, or press Command-Z. The thousands separators disappear, and the cells show amounts such as $1200.00.
2. Choose Edit > Redo Change Format, or press Shift-Command-Z. The separators come back.

You now have a complete budget for one household. In the next lesson, [Adding a dimension](18-tutorial-budget-third-category.md), you split it between two people.

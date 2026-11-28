<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Budget 3: Adding a dimension {#tutorial-budget-third-category}

In this lesson the budget gets a third category, Person, so that it holds the spending of two people, Anna and Ben. Then you rearrange the table without changing any data. Start with the model Budget from [Entering numbers](17-tutorial-budget-data.md).

## Add a category {#budget-add-category}

A category adds a new dimension to every cell.

1. Click any cell of the table, so that no category tile is selected.
2. Choose Create > Category. A new category appears at the end of the rows, with its name selected.
3. Type `Person` and press Return.

A new tile, Person, joins the tile Expense, and each expense name now has one row of its own, named Item C1. All numbers you entered belong to Item C1.

## Name the people {#budget-name-people}

1. Click any row name Item C1.
2. Type `Anna` and press Return.
3. Press Return. A new item appears after Anna, with its name selected.
4. Type `Ben` and press Return.

Each expense row now has two rows, Anna and Ben. Anna’s rows hold the numbers you entered. Ben’s rows are empty, except for the Total row, which shows $0.00.

## Show one person at a time {#budget-pages}

A category in the pages area shows one of its items at a time, like the pages of a book.

1. Control-click the tile Person to open its shortcut menu, and choose Move to Pages. The table now shows only Anna’s numbers. Next to the tile Person are a pop-up menu that reads Anna and buttons for the previous and next page.
2. Click the next page button next to the tile Person.

The pop-up menu now reads Ben, and the table shows Ben’s page: empty, except for the Total row.

## Enter Ben’s numbers {#budget-ben-data}

Ben shares the rent and food with Anna, so his budget has only transport and fun.

1. Make sure the pop-up menu next to the tile Person reads Ben, then select the six cells of the Transport row.
2. Choose Worksheet > Data Fill…, enter `80` in Start and `0` in Step, and click the Fill button.
3. Select the six cells of the Fun row.
4. Choose Worksheet > Data Fill…, enter `120` in Start and `0` in Step, and click the Fill button.

Ben’s Total row shows $200.00 in every month. The group summary works on every page without a new formula.

## Turn the table {#budget-pivot}

You can move categories between rows, columns, and pages at any time. The data stays the same; only the layout changes.

1. Control-click the tile Expense and choose Move to Columns.
2. Control-click the tile Month and choose Move to Rows. The months now run down the rows, and Rent, Food, Transport, Fun, and Total run across the columns.
3. Control-click the tile Person and choose Move to Columns.

Each expense column now splits into Anna and Ben, so you see both people side by side. You can also drag a tile to another area instead of using the shortcut menu.

## What’s next {#budget-whats-next}

You have built a model with three categories and arranged it in several ways. To learn more:

- [Working with data](03-data.md) — more ways to add, group, sort, and hide items.
- [Views](06-views.md) — keep several layouts of the same data side by side.
- [Formats and styles](07-formats-and-styles.md) — fonts, colors, and lines.

The next tutorial, [Building the sales model](19-tutorial-sales-model.md), uses formulas, views, and a presentation with a chart.

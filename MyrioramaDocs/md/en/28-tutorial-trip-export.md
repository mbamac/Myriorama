<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Trip 4: Exporting and sharing {#tutorial-trip-export}

In this last lesson you look at two worksheets side by side, export the budget as a CSV file that other apps can read, and preview the model in the Finder. Start with the model Trip from [A budget on another worksheet](27-tutorial-trip-budget.md), with the worksheet Budget shown.

## Open a worksheet in a second window {#trip-second-window}

A second window shows another part of the same model, so you can watch one worksheet while you change the other.

1. In the sidebar, Command-click the line that starts with Trip. The worksheet Trip opens in a window of its own, and in the sidebar of the first window a window icon marks Trip as open in another window. If the new window opens as a tab, choose Window > Move Tab to New Window.
2. If the first window now shows Trip too, click the line that starts with Budget in its sidebar.
3. In the new window, click the cell where 5/10/2026 and Transport meet, type `20`, and press Return.
4. Look at the first window, which shows Budget. The Spent cell of Transport now shows 160, and its Left cell shows -10.
5. Close the second window with File > Close.

Both windows showed the same model. Edit > Undo in either window undoes changes made in both windows.

## Export the budget {#trip-export}

Export Text writes the view shown in the window to a text file.

1. Make sure the window shows the worksheet Budget.
2. Choose File > Export Text….
3. Make sure Item names is selected and Formatted values is deselected.
4. For Scope, select Current view.
5. For Delimiter, choose Comma.
6. Click Export. A save panel opens with the name `Trip.csv`.
7. Choose a folder and click Save.

The file holds one line for each row of the view, with the column names first:

```
Expense,Planned,Spent,Left
Hotel,700,520,180
Meals,300,285,15
Transport,150,160,-10
Museums,100,90,10
```

Other spreadsheet apps can open it.

## Preview the model in the Finder {#trip-quick-look}

Quick Look shows a model without opening Myriorama.

1. In Myriorama, choose File > Save, so that the file holds all your changes.
2. In the Finder, select the file `Trip.myriorama`.
3. Press Space bar.

The preview shows each view of the model as a page, starting with the view last shown in a window. Press Space bar again to close it.

## What’s next {#trip-whats-next}

You have imported data, extended it with dates and formulas, linked two worksheets, and shared the result. To learn more:

- [Files](13-files.md) — all options of Import Text and Export Text, and Quick Look.
- [Formulas](04-formulas.md#other-worksheets) — references to other worksheets.
- [Views](06-views.md#open-in-new-window) — parts of a model in windows of their own.
- [Keyboard shortcuts](14-keyboard-shortcuts.md) — work faster with the keyboard.

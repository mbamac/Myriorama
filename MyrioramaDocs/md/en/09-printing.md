<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Printing {#printing}

You can print the view or the presentation shown in the window. Each view and each presentation keeps its own page setup, saved with the model.

## Page Setup {#page-setup}

Choose File > Page Setup… (Shift-Command-P). The system’s page setup sheet opens with Myriorama’s own fields added. Paper size, orientation, and scale (10% to 1000%) are set in the system’s fields. For a view, Myriorama adds:

- Content — select Data pane, Formula pane, or both to choose what prints. With both selected, Both panes on same page puts the formulas under the table on its last page when they fit; otherwise they print on pages of their own.
- Print item names on — All pages, or Top & left pages, which prints item names only on the first row and the first column of pages.
- Page order — Left to right prints the pages across each strip of rows before going down; Top to bottom goes down each strip of columns before moving right.
- Margins — Top, Bottom, Left, and Right, in the units set in Settings. Each margin can be up to half of the paper’s height (top and bottom) or width (left and right). By default, the top and bottom margins are 1 inch and the side margins half an inch.
- Center horizontally and Center vertically — place the table in the middle of the page.
- Fit to page — shrinks the table so it fits one page, down to 10%; it never enlarges the table. While it’s on, the system’s scale isn’t used for the table.
- First page number — the number of the first page, from 1 to 9999.
- Header/Footer… — opens the header and footer editor.

For a presentation, only the margins (half an inch on every side by default) and Header/Footer… are added. The size of its pages is the paper without the margins, and it prints as many pages as set in the Page tab of the inspector; the system’s scale scales what prints on each page.

Click OK to keep the changes. They are one step you can undo with Edit > Undo Change Page Setup.

## Headers and footers {#headers-and-footers}

Click Header/Footer… in Page Setup to edit the header and the footer. Headers and footers print in the top and bottom margins; keep them small enough to fit. Type text and insert codes with the Insert buttons:

| Button | Code | Prints |
|---|---|---|
| Page | `{#}` | The page number, counted from First page number |
| Pages | `{P}` | The number of pages |
| Date | `{D}` | The date of printing |
| Time | `{T}` | The time of printing |
| View | `{V}` | The name of the view; empty for a presentation |
| Part | `{W}` | The name of the worksheet or presentation |
| Model | `{M}` | The name of the model |
| File | `{N}` | The full path of the model file; empty for a model that hasn’t been saved |
| Left | `{L}` | Text after it goes on the left |
| Center | `{C}` | Text after it goes in the center |
| Right | `{R}` | Text after it goes on the right |

Without a code, text goes on the left. An alignment code also applies to the following lines of a header or footer with several lines.

Use Font and Size to insert a font code; choose Default in the Font menu to insert `{F}`, which returns to the default font. `{F "Helvetica"}` sets a family, `{F 12}` a size, and `{F B I U}` bold, italic, and underline. The Size menu offers 8 to 24 points; you can type sizes from 4 to 96. Write `{{` to print a `{`. The default header is `{C}{M}`, the model name in the center; the default footer is `{C}Page {#}`.

## Page breaks {#page-breaks}

Myriorama breaks a large table into pages by itself. To break it at a place of your choice, select cells or item names and choose Worksheet > Add Page Break: a break goes under the last selected row and after the last selected column, but not after the last row or column of the table. To remove breaks, select cells or names and choose Worksheet > Clear Page Break, which removes the breaks after every row and column the selection covers.

To see where pages break, turn on Page breaks in the View tab of the inspector. For a presentation with more than one page, Show page breaks in the Page tab shows dashed lines between the pages.

## Printing {#printing-pages}

Choose File > Print… (Command-P). The system’s print panel shows a preview of the pages. When cells or items are selected in a view, the panel offers Print: All or Selection. Click Print. To save the pages as a PDF, use the PDF menu at the bottom of the panel.

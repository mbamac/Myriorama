<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sales 6: Printing a report {#tutorial-sales-printing}

In this lesson you set up the printed pages of the full table, put Cocoa on a page of its own, and save the pages as a PDF file. Then you print the presentation. Start with the model Sales from [A presentation with a chart](23-tutorial-sales-presentation.md).

## Set up the pages {#sales-page-setup}

Each view and each presentation keeps its own page setup. The full table is wider than a portrait page, so print it in landscape.

1. In the sidebar, click By product under Sales.
2. Choose File > Page Setup…. The page setup sheet opens. Myriorama’s fields are at the bottom of the sheet; if they’re hidden, click the disclosure triangle next to Myriorama.
3. For Orientation, click the landscape button.
4. In Content, deselect Formula pane, so that only the table prints.
5. Select Center horizontally.
6. Click Header/Footer….
7. Click in the Footer field and press Command-A.
8. Type `{L}{V}{R}Page {#} of {P}`.
9. Click an empty part of the sheet to close the header and footer editor.
10. Click OK.

The footer of each page now shows the name of the view on the left and the page number with the number of pages on the right, such as Page 1 of 2. The header keeps its default, the name of the model in the center.

## Add a page break {#sales-page-break}

Myriorama breaks a large table into pages by itself. You can also choose where a page ends.

1. Click the row name Cocoa. The three rows of Cocoa are selected.
2. Choose Worksheet > Add Page Break.
3. Choose View > Show Inspector if the inspector isn’t shown.
4. Click View at the top of the inspector, and select Page breaks.

A line under the Revenue row of Cocoa shows where the first page ends.

## Save the pages as a PDF {#sales-print-pdf}

A PDF file keeps the printed pages to share or print later.

1. Choose File > Print…. The print panel shows a preview of the first page, with the rows of Cocoa.
2. Look at the second page in the preview: it shows Coffee and Tea.
3. Choose Save as PDF from the PDF menu at the bottom of the panel.
4. Enter `Sales by product` as the name, choose a folder, and click Save.

The folder now holds the file `Sales by product.pdf` with two pages. To print on paper instead, choose a printer in the print panel and click Print.

## Print the presentation {#sales-print-presentation}

The presentation has its own page setup, with the default header and footer.

1. In the sidebar, click Report.
2. Choose File > Print….

The preview shows the page of the presentation with its title, chart, and table, with the default header and footer. Click Print, or save it as a PDF as before.

## What’s next {#sales-whats-next}

You have built a model with formulas, groups, two views, a presentation, and a printed report. To learn more:

- [Formulas](04-formulas.md) — all the rules of formulas, including `In` clauses and positions such as `[PREV]`.
- [Functions](05-functions.md) — all functions you can use in formulas.
- [Presentations](08-presentations.md) — drawings, pictures, and all chart settings.
- [Printing](09-printing.md) — every field of Page Setup and all header and footer codes.

The next tutorial, [Importing a CSV file](25-tutorial-trip-import.md), brings in data from a text file and works with dates.

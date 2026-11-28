<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Files {#files}

## Models {#models}

A model is saved as one file with the extension `.myriorama`, of the type Myriorama Model. The file holds the worksheets with their data, formulas, views, and styles; the presentations; the model settings; your format codes; the selection and page shown in each view, and the view you used last. Results of formulas aren’t stored; Myriorama calculates them when you open the model.

Use the standard commands of the File menu: New, Open, Open Recent, Close, Save, Duplicate, Rename, Move To, and Revert To. macOS saves your changes as you work and keeps earlier versions; choose File > Revert To > Browse All Versions to go back to one. Every change can be undone with Edit > Undo.

If a file can’t be opened, an alert says why:

- This model was made with a newer version of Myriorama. — Open it with the newer version.
- This file isn’t a Myriorama model or is damaged. — Open a copy saved earlier, if you have one.

## Sample model {#sample-model}

Choose Help > Open Sample Model to open a finished model as a new, unsaved document. It has one worksheet, Travel, with the categories Travel, Hours, and Country, the views Full Report and View2, a group with a summary, and formulas you can explore and change. Your changes don’t affect the sample; to keep them, save the model under a name of your own.

## Importing text {#importing-text}

You can read data from a text file whose fields are separated by tabs, commas, semicolons, spaces, or another character, such as a file exported from another spreadsheet app.

1. Choose File > Import Text….
2. Choose a text, CSV, or TSV file and click Open.
3. In the Import Text sheet, set the options. The preview shows the first 10 rows and 50 columns as they will be read.
4. Click Import.

Options:

- Import as — New model opens the data in a new model; Worksheet in current model adds a worksheet to the model.
- Use first row for item names and Use first column for item names — take the item names from the first row or column instead of the data. Myriorama selects them when the file looks like it has names there.
- Delimiter — Tab, Comma, Semicolon, Space, or Other, with the character typed in the field next to the list. Other takes exactly one character, not a quotation mark. Comma is suggested for `.csv` files and Tab for `.tsv` files. With Space, runs of spaces count as one separator.
- Encoding — Automatic, UTF-8, UTF-16, Windows Latin 1, ISO Latin 1, Mac OS Roman, DOS Latin 1, or DOS Latin US. Automatic uses the byte order mark when the file has one, then UTF-8 when the file is valid UTF-8, and Windows Latin 1 otherwise.

Myriorama suggests the item name settings again when you change the delimiter or encoding, so set them last. If the file is empty or can’t be read in the chosen encoding, the sheet says so under the preview and Import is unavailable. If the file can’t be opened at all, the status bar says The file can’t be opened.

Each line of the file becomes an item of `Category A` in the rows, and each field becomes an item of `Category B` in the columns. Fields in quotation marks are kept as text; other fields are read as if you typed them, with the format their entry suggests. Empty names get default names, and repeated names get a number, such as `East 2`; the status bar then says Some item names were changed to keep them unique. Myriorama remembers the delimiter you chose when you click Import.

## Exporting text {#exporting-text}

1. Choose File > Export Text….
2. Set the options in the Export Text sheet and click Export.
3. Choose a name and a place for the file and click Save.

Options:

- Item names — writes the names of the column items as the first lines and the names of the row items as the first fields. An item in a group is written with its groups, such as `Europe.France`, and the names of the row categories stand in the corner.
- Formatted values — writes values as the cells show them; otherwise values are written in full, with numbers in your region’s notation.
- View separator — puts an empty line between pages and views.
- Scope — Current view, the view in this window; Open views, the views of this worksheet open in windows; or Entire model, one view of each worksheet: the current view for this worksheet and the first view for the others. In a presentation, only Open views and Entire model are offered.
- Delimiter — Tab, Comma, Semicolon, Space, or Other.

The file is named after the model, or Untitled for a model that isn’t saved, and gets the extension `.tsv` for tabs, `.csv` for commas, and `.txt` otherwise. Hidden items are left out, and collapsed groups are written as their summary. Each page of a view is written as a block of rows. Myriorama remembers your choices except Scope. If the file can’t be saved, the status bar says The text file couldn’t be saved; if you cancel the save panel, the sheet stays open.

## Quick Look {#quick-look}

In the Finder, Quick Look shows a model without opening Myriorama. Press Space bar on a `.myriorama` file to see each view as a page, starting with the view used last, then the views of all worksheets in the order of the sidebar. Presentations aren’t shown. If calculating takes more than 2 seconds, the preview leaves out values calculated by formulas and says Values calculated by formulas aren’t shown. When a view doesn’t fit on its page, the preview says Only part of this view fits on the page. The icon of a model file shows the top-left part of its last view.

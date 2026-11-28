<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Trip 1: Importing a CSV file {#tutorial-trip-import}

In this tutorial you track the costs of a city trip. The data starts in a text file, as it would when it comes from another app. This lesson brings it into Myriorama; the next lessons add days, totals, a budget, and an export.

## Make the text file {#trip-make-file}

The file has one line for each day and the costs separated by commas.

1. Open TextEdit and choose File > New.
2. Choose Format > Make Plain Text.
3. Type these lines, exactly as shown:

   ```
   Day,Hotel,Meals,Transport,Museums
   5/4/26,140,45,20,25
   5/5/26,140,60,15,0
   5/6/26,120,50,35,30
   5/7/26,120,40,10,15
   5/8/26,0,30,60,0
   ```

4. Choose File > Save, enter `trip` as the name, choose a folder, and click Save. TextEdit saves the file as `trip.txt`.

## Import the file {#trip-import}

1. In Myriorama, choose File > Import Text…. If the command isn’t available, choose File > New first; Import Text works from an open window.
2. Select `trip.txt` and click Open. The Import Text sheet opens, with a preview of the data.
3. Under Import as, select New model.
4. For Delimiter, choose Comma. The preview now shows the values in separate columns.
5. Make sure Use first row for item names is selected, then select Use first column for item names.
6. Click Import.

A new model opens. Its rows are the five days, from 5/4/26 to 5/8/26, and its columns are Hotel, Meals, Transport, and Museums. The word Day from the first line isn’t used, because it stands where the row names and the column names meet.

**Note:** Myriorama selects the item name options when the file looks like it has names. The dates in the first column look like numbers, so you select Use first column for item names yourself.

## Name the categories {#trip-name-categories}

The imported categories have default names.

1. Click the tile Category A, type `Day`, and press Return.
2. Click the tile Category B, type `Expense`, and press Return.

## Name the worksheet {#trip-worksheet-name}

The imported worksheet is named Worksheet1. A later lesson refers to it by name, so give it a short one.

1. In the sidebar, click the line Worksheet1 · View1 and press Return. A field for the name opens.
2. Press Command-A, type `Trip`, and press Return.

The line now reads Trip · View1.

## Save the model {#trip-save}

1. Choose File > Save.
2. Enter `Trip` in the Save As field, choose a folder, and click Save.

The model Trip holds the costs of five days in four kinds of expenses. In the next lesson, [Adding days](26-tutorial-trip-days.md), you extend the trip by two days.

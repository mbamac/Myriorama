<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Formats and styles {#formats-and-styles}

Formats and styles change how cells, item names, and lines look without changing the data. Select cells or item names, then use the Format menu, the toolbar, the status bar, or the Style tab of the inspector.

Styles belong to the worksheet and appear in all of its views. To give a view styles of its own, turn off Apply styles to all views in the View tab of the inspector. See [View settings](06-views.md#view-settings).

## Number formats {#number-formats}

A number format sets how numbers, dates, and times appear. Choose Format > Number Format, click Number Format in the toolbar, use the number format pop-up menu in the status bar, use Number format in the Style tab, or Control-click a cell and choose Number Format:

- General — shows the value as it is.
- Number — a number with the settings below. Choose Decimal places (0 to 15), and turn on or off:
  - Currency — adds the currency symbol of your region.
  - Thousands separator — groups digits by thousands. Not available with Scientific.
  - Negative in parentheses — shows negative numbers in parentheses instead of with a minus sign.
  - Scientific — shows the number with an exponent, such as `1.5E+03`.
  - Percent — shows the value times 100, with a percent sign.

  Currency, Scientific, and Percent exclude each other.
- Date/Time — the built-in date and time formats, your own date and time formats, and the date and time formats of your region (short, medium, and long dates; short and medium times).
- Custom — the built-in number formats and your own number formats.

Decimal and thousands separators and the currency symbol of the Number format follow your region settings. When Auto-format cells is on in Settings, a cell in the General format takes the format of what you enter, such as `$1,200` or `25-Sep-93`. See [Entering data](03-data.md#entering-data).

## Format codes {#format-codes}

To define your own formats, choose Worksheet > Edit Formats…, or Edit Formats… at the end of the Date/Time and Custom submenus. The Formats sheet lists the format codes; built-in codes are gray and can’t be deleted. Type a code in New format. The preview below the field shows the value of the active cell in that format; when the active cell holds no number, it shows the current date and time for a date code, or 1234.5 for a number code. A code that can’t be used shows a message instead. Click Add, or press Return in the field, to add the code; select a code and click Delete to remove it. Click Done to keep the changes; a valid code typed but not added is added too. Your formats are saved with the model.

A code is a number code when it contains an unquoted `0` or `9`, or has no date or time codes; otherwise it’s a date and time code.

In both kinds of codes, characters that aren’t codes are shown as they are, such as `$` in `$,0.00`. To show a character that would otherwise be a code, put a backslash before it (`\0`), or put text in quotation marks (`"units"`).

### Number codes {#number-codes}

| Code | Meaning |
|---|---|
| `0` | A digit, shown even when it’s a leading or trailing zero. |
| `9` | A digit, left out when it’s a leading or trailing zero. |
| `.` | The decimal separator of your region, shown when at least one fraction digit is shown. |
| `,` | Before the decimal point anywhere in the code: group digits by thousands with the separator of your region. |
| `%` | Show the value times 100, followed by `%`. |
| `E+0`, `E-0`, `e+0`, `e-0` | Show an exponent. With `+`, the exponent always has a sign; with `-`, only negative exponents do. The number of zeros sets the least number of exponent digits. |

A code can have up to three sections separated by semicolons: for positive numbers, for zero, and for negative numbers. With two sections, the first is for zero and positive numbers and the second for negative numbers. Negative numbers in their own section are shown without a minus sign, so you can write `0;(0)`.

Built-in number codes: `0`, `0.00`, `0%`, `0.00%`, `0E+00`, `0.00E+00`, `0e+00`, `0.00e+00`, `$,0;($,0)`, and `$,0.00;($,0.00)`.

### Date and time codes {#date-time-codes}

| Code | Shows |
|---|---|
| `d`, `dd` | Day of the month: `5`, `05` |
| `Mo`, `MMo` | Month number: `3`, `03` |
| `Mon` | Month abbreviation: `Mar` |
| `Month` | Month name: `March` |
| `Wday` | Weekday abbreviation: `Mon` |
| `Weekday` | Weekday name: `Monday` |
| `yy` | Year: two digits for 1900 to 1999, otherwise four digits |
| `yyyy` | Year: four digits |
| `h`, `hh` | Hour: `9`, `09` |
| `Mi`, `MMi` | Minutes: `5`, `05` |
| `s`, `ss` | Seconds: `5`, `05` |
| `AMPM` | AM or PM; with it, hours run from 1 to 12 |

Codes aren’t case-sensitive, except that the capitalization of a name code sets the capitalization of the name: `mon` shows `mar`, `Mon` shows `Mar`, and `MON` shows `MAR`. Month and weekday names are always in English. `m` and `mm` mean minutes when the code before them, with only separators between, is an hour code, and the month otherwise.

Built-in date and time codes: `Mo/d/yy`, `Mo/d`, `d-Mon-yy`, `d-Mon`, `Mon-yy`, `Month d, yyyy`, `Weekday, Month d, yyyy`, `h:MMi AMPM`, `h:MMi:SS AMPM`, `HH:MMi`, `HH:MMi:SS`, and `Mo/d/yy h:MMi AMPM`.

## Fonts {#fonts}

- Choose Format > Bold, Italic, or Underline, or click them in the toolbar, to turn the emphasis on or off. Format > Strikethrough has no toolbar button.
- Choose Format > Font > Family to choose a font family, or System for the system font.
- Choose Format > Font > Size to choose a size, or set any size from 6 to 72 points in the Style tab.
- Choose Format > Font > Show Fonts to open the Fonts window.

The font pop-up menu in the status bar shows and changes the font of the selection. New models, new worksheets, and worksheets imported from text use the default font set in Settings.

## Colors {#colors}

In the Style tab, under Colors:

- Text color — Automatic follows the light or dark appearance; or choose a color from the palette or the color picker.
- Fill color — None, or a color from the palette or the color picker.

The palette shows the eight custom colors set in Settings. See [Settings](12-settings.md#custom-colors).

## Lines {#lines}

In the Style tab, under Lines, choose which lines to change in Apply to, then their Line style and Line color.

- With cells selected, Apply to offers Selected item.
- With item names selected, Apply to offers Selected item, All grid lines at this level, and Divider line at this level.
- With the whole table selected, Apply to offers All grid lines, All divider lines, Top & bottom border, and Left & right border.

Line styles: None, Thin, Medium, Thick, Double, Dashed, Dotted, and Dash-dot. Line color Automatic uses the system gray of grid lines.

## Alignment {#alignment}

Choose Format > Alignment, or use Alignment in the Style tab:

- Smart — numbers on the right, text on the left.
- Left, Center, Right — align all values that way.

## Column widths and row heights {#sizes}

Drag the edge of an item name to change the width of a column or the height of a row; the status bar shows the size while you drag. With several items selected, all of them change. Double-click the edge to fit the size to the contents. Dragging until the size is less than 3 points hides the item; the status bar shows Hide. Sizes are shown in the units set in Settings.

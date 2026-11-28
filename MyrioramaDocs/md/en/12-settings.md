<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Settings {#settings}

Myriorama has three levels of settings: app settings, which apply to every model; model settings, saved with each model; and view settings, saved with each view.

## App settings {#app-settings}

Choose Myriorama > Settings… (Command-Comma). All settings are in the General pane. Click Restore Defaults to set them all back to their defaults.

![The General pane of Myriorama Settings](images/12-settings.png)

| Setting | Values | Default | Effect |
|---|---|---|---|
| Appearance | System, Light, Dark | System | The appearance of Myriorama’s windows |
| Show worksheet grid | On, off | Off | Shows the grid outside the table in views whose Worksheet grid setting is on |
| Auto-format cells | On, off | On | A cell in the General format takes the format of what you enter or paste |
| Replicate styles when adding items | On, off | On | New items take the styles and size of the item they’re added next to |
| Default font | System or a font family; size 6 to 72 | System, 13 | The font of new models, new worksheets, imported worksheets, and new objects in presentations; existing worksheets keep their font |
| Monospace font | System Monospaced or a fixed-width family; size 6 to 72 | System Monospaced, 13 | The font of the formula pane |
| Automatic group summary | None, Total, Average, Minimum, Maximum, Count, Standard Deviation, Custom | None | The summary each new group gets |
| Overlap info for new models | Off, On, Audit | On | The Overlap info setting of new models |
| Units | Inches, Centimeters, Points, Picas | Centimeters in regions that use the metric system, Inches elsewhere | The units of margins and of sizes shown while you drag |
| Sort numbers | First, Last | First | Whether numbers sort before or after texts in Worksheet > Sort Items… |
| Custom colors | Eight colors | White, light gray, gray, light yellow, light green, light blue, light pink, light orange | The palette of the color menus |
| Marking color | Green, or a color you choose | Green | The color of marked cells and formulas |

### Auto-format cells {#auto-format-cells}

When Auto-format cells is on, entering `$1,200` in a cell with the General format shows it as currency, and entering `25-Sep-93` shows it as a date in that format. Cells that already have a number format keep it. Text you paste from another app is read the same way. See [Entering data](03-data.md#entering-data).

### Custom colors {#custom-colors}

The eight custom colors appear in the color menus of the Style tab (Text color, Fill color, and Line color), in the Style and Chart tabs of presentations, and in Marking color. Click a color well in Settings to change one.

### Marking color {#marking-color}

The marking color shows which cells a formula calculates and which formulas calculate a cell. Choose one of the custom colors or use the color picker; click Green to go back to the default color. See [Marking cells](04-formulas.md#marking-cells).

## Model settings {#model-settings}

Model settings are saved with the model, and you can undo changes to them.

In the Recalc tab of the inspector:

| Setting | Values | Default | Effect |
|---|---|---|---|
| Recalculate | Automatically, Manually | Automatically | Whether formulas are recalculated when data changes, or only when you click Calc in the status bar or choose Worksheet > Recalculate; switching back to Automatically brings the results up to date |
| Iterations | 1 to 32,767 | 1 | How many times cells that depend on each other are calculated |

In the Formulas tab of the inspector, shown in place of Style and View while a formula is selected or typed:

| Setting | Values | Default | Effect |
|---|---|---|---|
| Auto-check formulas | On, off | On | When off, a formula you type or paste is stored unchecked and isn’t calculated until you choose Worksheet > Check Formulas or click its state icon |
| Inline formula errors | On, off | On | Whether messages appear below formula lines |
| Overlap info | Off, On, Audit | On | What the formula lines say about overlapping formulas |
| Auto-mark calculated cells | On, off | On | Whether selecting a formula marks its cells |

See [Formulas](04-formulas.md).

## View settings {#view-settings-list}

View settings are in the View tab of the inspector and are saved with each view. See [View settings](06-views.md#view-settings).

## Presentation settings {#presentation-settings}

Presentation settings are in the Page tab of the inspector and are saved with each presentation. See [Pages](08-presentations.md#pages).

## Text input {#text-input}

By default, Myriorama turns off smart quotes, smart dashes, text replacement, automatic spelling correction, automatic period substitution, automatic capitalization, text completion, link and data detection, spell checking, and grammar checking, because they would change formulas and names.

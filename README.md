<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Myriorama

Myriorama is a multidimensional spreadsheet for the Mac. Instead of rows and columns of anonymous cells, you name your data with items grouped in categories, write formulas in plain words, such as `Next Year = This Year * 1.2`, and rearrange the same data into different views by dragging category tiles.

![Myriorama window with a worksheet of three categories, its formulas, and the inspector](Myriorama.png)

## Background

Myriorama is inspired by a nearly forgotten spreadsheet from the last century, one that separated data, formulas, and layout long before it was common. It is a clean-room reimplementation: it was rebuilt from publicly available information only, without access to the original program’s code.

Myriorama can’t open, import, or export files of the program that inspired it, or of any other spreadsheet. It has its own file format and exchanges data with other apps only as plain delimited text.

The name comes from 19th-century picture cards that could be laid side by side in any order to form endless landscapes.

## Just for fun

Myriorama is a hobby project, and it may contain bugs. Please don’t rely on it for everyday professional work — explore it, play with it, and enjoy a different way of thinking about spreadsheets.

## Features

- Categories and items instead of cell addresses; up to twelve categories per worksheet.
- Pivoting by dragging category tiles between rows, columns, and pages.
- Formulas written with item names, groups with summaries, and a library of functions.
- Several views of the same worksheet, each with its own layout, styles, and formats.
- Presentations with live tables, charts, text, and drawings.
- Printing with page setup, headers, footers, and page breaks.
- Text import and export, Quick Look previews and thumbnails.
- Help book and tutorials in English and Polish; the app itself is in English.

## Requirements

- macOS 27.2 or later
- Xcode 27 (Swift 6) to build from source

## Download

A ready-to-run copy of the app is available on the [Releases](../../releases) page of this repository.

## Building

To build it yourself, open `Myriorama.xcodeproj` in Xcode, choose the `Myriorama` scheme, and run. The calculation engine is a separate Swift package in `MyrioramaCore`, built automatically with the app.

## Documentation

The manual and tutorials are in `MyrioramaDocs/`:

- English — [web pages](MyrioramaDocs/html/en/index.html), [Markdown](MyrioramaDocs/md/en/index.md)
- Polish — [web pages](MyrioramaDocs/html/pl/index.html), [Markdown](MyrioramaDocs/md/pl/index.md)

The same help is built into the app and opens from its Help menu.

If you would like the documentation in your language, ask for it on the [Issues](../../issues) page. Please keep in mind that the translation will be made by AI…

If you would like the app itself in your language, [Claude Code](https://claude.com/claude-code) will be your best friend… 😉

## Credits

The whole program — source code, tests, help, tutorials, and even the app icon — was written by [Claude](https://claude.ai), an AI model by Anthropic. The only part made by hand is the logo: a word set in the Zapfino typeface and converted to artwork.

## License

Myriorama is free software, released under the GNU General Public License, version 3 or later (GPL-3.0-or-later). See [LICENSE](LICENSE).

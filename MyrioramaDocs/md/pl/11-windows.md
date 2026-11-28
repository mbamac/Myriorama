<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Okna {#windows}

Ten rozdział wymienia części okien programu Myriorama, jego menu podręczne i okna dialogowe otwierane nad oknem modelu.

## Okno modelu {#model-window}

Okno modelu ma pasek boczny po lewej, panel danych i panel formuł pośrodku (albo prezentację), pasek stanu u dołu i inspektor po prawej. Nowy lub otwarty model otwiera się jako karta okna modelu na pierwszym planie. Każde okno pamięta wysokość panelu formuł, to, czy panel formuł i inspektor są pokazane, oraz część, którą pokazuje. Jeśli w Ustawieniach systemowych nie włączysz opcji Zamykaj okna przy kończeniu pracy z aplikacją, po ponownym otwarciu programu Myriorama okna wracają w takim stanie, w jakim były przy zakończeniu pracy. Zobacz [Wprowadzenie](01-introduction.md#the-model-window).

### Pasek boczny {#sidebar-list}

Pasek boczny wymienia arkusze z ich widokami pod Worksheets, a prezentacje pod Presentations, gdy model je ma. Arkusz z jednym widokiem zajmuje jeden wiersz, np. `Worksheet1 · View1`; arkusz z kilkoma widokami ma wiersz, który możesz rozwinąć.

- Kliknij wiersz, żeby pokazać tę część w oknie.
- Naciśnij Return albo kliknij wiersz dwukrotnie, żeby zmienić jego nazwę; naciśnij Esc, żeby anulować. W pojedynczym wierszu arkusza z jednym widokiem zmienia to nazwę arkusza; menu podręczne tego wiersza ma Rename Worksheet i Rename View.
- Naciśnij Delete, żeby usunąć zaznaczony widok albo prezentację. Usunięcie jedynego widoku arkusza usuwa arkusz; ostatniego arkusza nie można usunąć. Hotviewy i wykresy, które pokazywały usunięty widok, stają się obrazami. Żeby usunąć arkusz z kilkoma widokami, kliknij jego wiersz z klawiszem Control i wybierz Delete.
- Kliknij wiersz widoku albo prezentacji z klawiszem Command, żeby otworzyć go w osobnym oknie. Ikona okna oznacza części otwarte w innym oknie.
- Gdy pasek boczny ma fokus klawiatury, Edit > Copy kopiuje pokazany widok, a Edit > Paste wkleja skopiowany widok jako nowy arkusz.
- Kliknij + u dołu paska bocznego, żeby dodać arkusz.

Zobacz [Arkusze i widoki](06-views.md#worksheets-and-views).

### Przyciski paska narzędzi {#toolbar-buttons}

Pasek narzędzi pokazuje ikony bez podpisów; przytrzymaj wskaźnik nad przyciskiem, żeby zobaczyć jego nazwę. Gdy okno pokazuje widok:

| Przycisk | Działanie |
|---|---|
| New Formula | Otwiera linię formuły dla zaznaczenia, zakończoną `=` |
| Add Item | Dodaje element za zaznaczonym |
| Add Category | Dodaje kategorię |
| Group | Grupuje zaznaczone elementy |
| Group Summary | Otwiera okno dialogowe Add Group Summary dla zaznaczonej grupy |
| Bold, Italic, Underline | Włączają albo wyłączają wyróżnienie zaznaczenia |
| Number Format | Ustawia format liczbowy zaznaczenia |
| Hide Items | Ukrywa zaznaczone elementy |
| Show All | Pokazuje wszystkie ukryte elementy |
| New View | Dodaje kopię bieżącego widoku |
| Hotview | Tworzy hotview z zaznaczenia |
| Inspector | Pokazuje albo ukrywa inspektor; jego podpowiedź brzmi Show Inspector albo Hide Inspector |

Gdy okno pokazuje prezentację:

| Przycisk | Działanie |
|---|---|
| Select, Line, Oval, Rectangle, Text Block | Wybierają narzędzie; kliknij z klawiszem Option, żeby narzędzie zostało po narysowaniu |
| Bring to Front, Send to Back | Zmieniają, które obiekty leżą na wierzchu |
| Group, Ungroup | Łączą obiekty w jeden albo rozdzielają grupę |
| Bold, Italic, Underline | Zmieniają zaznaczone bloki tekstu |
| Inspector | Pokazuje albo ukrywa inspektor; jego podpowiedź brzmi Show Inspector albo Hide Inspector |

Paska narzędzi nie można dostosować.

### Karty inspektora {#inspector-tabs}

Inspektor ma stałą szerokość i u góry pokazuje nazwę zaznaczenia albo Formula i jej numer, gdy zaznaczona jest jedna linia formuły.

Dla widoku:

- Style – format liczbowy, czcionka, kolory, linie i wyrównanie zaznaczenia. Zobacz [Formaty i style](07-formats-and-styles.md).
- View – co pokazuje widok. Zobacz [Ustawienia widoku](06-views.md#view-settings).
- Formulas – pojawia się zamiast Style i View, gdy formuła jest zaznaczona albo wpisywana. Zobacz [Ustawienia modelu](12-settings.md#model-settings).
- Recalc – przeliczanie i iteracje. Zobacz [Przeliczanie](04-formulas.md#recalculation).
- Notes – notatka widoku.

Dla prezentacji:

- Style – położenie, rozmiar, linie, kolory, cień i tekst zaznaczonych obiektów. Zobacz [Styl obiektu](08-presentations.md#object-style).
- Chart – ustawienia zaznaczonego wykresu. Zobacz [Ustawienia wykresu](08-presentations.md#chart-settings).
- Page – siatka i strony. Zobacz [Strony](08-presentations.md#pages).
- Notes – notatka prezentacji.

## Menu podręczne {#shortcut-menus}

Kliknij element z klawiszem Control, żeby zobaczyć jego menu podręczne. Jeśli element należy do zaznaczenia, polecenie działa na całe zaznaczenie; w przeciwnym razie działa na element, który kliknięto z klawiszem Control. Rename, polecenia kafelków kategorii i polecenia paska bocznego zawsze działają na ten element.

| Miejsce | Polecenia |
|---|---|
| Komórki | Cut, Copy, Paste, Paste Special…, Clear…, New Formula, Mark Formulas, Hide Items, Chart (niedostępne, gdy zaznaczenie nie daje żadnej serii albo daje ich więcej niż 23), Number Format |
| Nazwy elementów | Add Item, Add Item Before, Delete Item (Delete Items, Delete Group), Rename, Create Item Group, Ungroup Items, Add Group Summary…, Collapse Group, Expand Group, Hide Items, Show Items, Sort Items…, New Formula |
| Kafelki kategorii | Add Category, Rename, Delete Category, Move to Rows, Move to Columns, Move to Pages, Move Earlier, Move Later |
| Linie formuł | Check, Mark Cells, Formula Overlap…, Cut, Copy, Paste, Delete |
| Pasek boczny, pusta część | New Worksheet, New Presentation, Paste |
| Pasek boczny, widok | Open in New Window, New View, Duplicate Worksheet, Rename (Rename Worksheet i Rename View w pojedynczym wierszu arkusza z jednym widokiem), Copy, Paste, Delete |
| Pasek boczny, arkusz | New View, Duplicate Worksheet, Rename, Paste, Delete |
| Pasek boczny, prezentacja | Open in New Window, New Presentation, Rename, Delete |

Komórki nie mają menu podręcznego podczas wpisywania formuły; nie ma go też pusta linia formuły ani linia w trakcie edycji. Strona prezentacji i jej obiekty nie mają menu podręcznego.

## Okna dialogowe {#sheets}

Te okna dialogowe otwierają się nad oknem modelu. W każdym naciśnij Return, żeby wybrać przycisk domyślny, i Esc, żeby anulować.

| Okno dialogowe | Otwiera je | Zobacz |
|---|---|---|
| Create Items | Create > Items… | [Dodawanie elementów](03-data.md#adding-items) |
| Add Group Summary | Worksheet > Add Group Summary… | [Podsumowania grup](03-data.md#group-summaries) |
| Clear | Edit > Clear… | [Czyszczenie komórek](03-data.md#clearing-cells) |
| Paste Special | Edit > Paste Special… | [Paste Special](03-data.md#paste-special) |
| Data Fill | Worksheet > Data Fill… | [Data Fill](03-data.md#data-fill) |
| Sort Items | Worksheet > Sort Items… | [Sortowanie elementów](03-data.md#sorting-items) |
| Formats (tylko Done, bez Cancel) | Worksheet > Edit Formats… | [Kody formatów](07-formats-and-styles.md#format-codes) |
| Functions | Functions… na pasku formuły, podczas wpisywania formuły | [Używanie funkcji](05-functions.md#using-functions) |
| Import Text | File > Import Text… | [Import tekstu](13-files.md#importing-text) |
| Export Text | File > Export Text… | [Eksport tekstu](13-files.md#exporting-text) |
| Add Hotview, Add Chart | Create > Hotview, Create > Chart, gdy model ma prezentacje | [Hotviewy](08-presentations.md#hotviews) |
| Paste Special (prezentacja) | Edit > Paste Special… w prezentacji | [Zaznaczanie i układanie obiektów](08-presentations.md#arranging-objects) |

Page Setup i Print używają paneli systemu; zobacz [Drukowanie](09-printing.md).

### Functions {#functions-sheet}

Okno dialogowe Functions wymienia wszystkie funkcje z ich sygnaturami i kategoriami. Wpisz część nazwy w polu Search, żeby zawęzić listę. Zaznacz funkcję, żeby przeczytać jej opis pod listą, a potem kliknij Insert, naciśnij Return albo kliknij funkcję dwukrotnie. Formuła dostaje nazwę funkcji z symbolami zastępczymi jej argumentów; pierwszy z nich jest zaznaczony, więc możesz od razu wpisać w jego miejsce.

## Functions Reference {#functions-reference-window}

Wybierz Help > Functions Reference, żeby otworzyć okno ze wszystkimi funkcjami. Zaznacz All Functions albo kategorię po lewej i wpisz część nazwy w polu Search na pasku narzędzi okna, żeby zawęzić listę. Zaznacz funkcję, żeby zobaczyć po prawej jej sygnaturę, kategorię i opis. Gdy żadna funkcja nie pasuje, lista pokazuje No functions match the search.

## About Myriorama {#about-window}

Wybierz Myriorama > About Myriorama, żeby zobaczyć wersję. Naciśnij Esc, kliknij przycisk zamykania albo kliknij inne okno programu Myriorama, żeby zamknąć to okno.

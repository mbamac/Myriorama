<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Menu {#menus}

Ten rozdział wymienia polecenia, które Myriorama dodaje do paska menu, menu po menu. Standardowe polecenia macOS, takie jak File > Open czy Window > Minimize, działają jak w innych programach i nie są tu opisane. Bez okna modelu dostępne są tylko About Myriorama, Settings…, Functions Reference i Open Sample Model. Gdy okno pokazuje prezentację, polecenia dotyczące komórek, elementów i formuł są niedostępne; nadal działają Import Text…, Export Text…, Page Setup…, Print…, Create > Worksheet, Create > Presentation, Recalculate, Open in New Window i polecenia inspektora. Gdy okno pokazuje widok, menu Presentation i Create > Draw są niedostępne. Większość poleceń jest też niedostępna podczas edycji komórki, nazwy lub formuły.

## Myriorama menu {#myriorama-menu}

### About Myriorama {#about-myriorama}

Pokazuje wersję programu Myriorama.

### Settings… {#settings-command}

Otwiera ustawienia programu (Command-Przecinek). Zobacz [Ustawienia](12-settings.md).

## File menu {#file-menu}

Oprócz standardowych poleceń New, Open, Open Recent, Close, Save, Duplicate, Rename, Move To i Revert To menu File ma:

### Import Text… {#import-text}

Wczytuje plik tekstowy do nowego modelu lub nowego arkusza. Zobacz [Import tekstu](13-files.md#importing-text).

### Export Text… {#export-text}

Zapisuje bieżący widok, otwarte widoki albo cały model do pliku tekstowego. Zobacz [Eksport tekstu](13-files.md#exporting-text).

### Page Setup… {#page-setup-command}

Ustawia papier, marginesy, nagłówek i stopkę pokazywanego widoku lub prezentacji (Shift-Command-P). Zobacz [Ustawienia strony](09-printing.md#page-setup).

### Print… {#print-command}

Drukuje pokazywany widok lub prezentację (Command-P). Zobacz [Drukowanie](09-printing.md#printing-pages).

## Edit menu {#edit-menu}

### Undo and Redo {#undo-redo}

Cofają ostatnią zmianę albo ją ponawiają (Command-Z, Shift-Command-Z). Menu podaje nazwę zmiany.

### Cut, Copy, and Paste {#cut-copy-paste}

Działają na komórkach, elementach, liniach formuł, widokach na pasku bocznym i obiektach w prezentacjach (Command-X, Command-C, Command-V). Zobacz [Wycinanie, kopiowanie i wklejanie](03-data.md#copy-and-paste).

### Paste Special… {#paste-special-command}

Wkleja wartości, style albo jedno i drugie, z opcjami (Option-Command-V). W prezentacji wkleja obraz lub tekst. Niedostępne, gdy nie ma czego wkleić, oraz gdy zaznaczone są nazwy elementów, całe elementy, kategoria lub formuły. Zobacz [Paste Special](03-data.md#paste-special).

### Clear… {#clear-command}

Usuwa dane lub style z zaznaczonych komórek (Option-Command-Delete). Niedostępne, gdy nie są zaznaczone żadne komórki albo gdy zaznaczone są formuły. Zobacz [Czyszczenie komórek](03-data.md#clearing-cells).

### Delete {#delete-command}

Usuwa zaznaczenie. Nazwa polecenia zależy od tego, co jest zaznaczone: Delete Item, Delete Items, Delete Group, Delete Category, Delete Formulas albo, w prezentacji, Delete. Delete Category jest dostępne tylko dla kategorii z jednym elementem, gdy arkusz ma inne kategorie. W panelu danych to samo robi klawisz Delete.

### Select Item Names {#select-item-names}

Zaznacza tylko nazwy zaznaczonych elementów. Niedostępne, gdy nie są zaznaczone żadne elementy.

### Select Cells Only {#select-cells-only}

Zaznacza tylko komórki zaznaczonych elementów. Niedostępne, gdy nie są zaznaczone żadne elementy.

### Add Item {#add-item-command}

Dodaje element za zaznaczonym. Dostępne tylko wtedy, gdy zaznaczona jest nazwa elementu. W panelu danych to samo robi Return. Zobacz [Dodawanie elementów](03-data.md#adding-items).

### Add Item Before {#add-item-before-command}

Dodaje element przed zaznaczonym. Dostępne tylko wtedy, gdy zaznaczona jest nazwa elementu. W panelu danych to samo robi Shift-Return.

### Add Category {#add-category-command}

Dodaje kategorię obok zaznaczonego kafelka albo na końcu wierszy, gdy żaden kafelek nie jest zaznaczony. Niedostępne, gdy arkusz ma 12 kategorii. Zobacz [Dodawanie kategorii](03-data.md#adding-categories).

### Edit Selection {#edit-selection}

Rozpoczyna edycję zaznaczonej komórki lub nazwy. W panelu danych to samo robi F2.

## View menu {#view-menu}

Oprócz standardowych poleceń dotyczących kart i pełnego ekranu menu View ma:

### Show Formula Pane and Hide Formula Pane {#formula-pane-command}

Pokazują lub ukrywają panel formuł (Option-Command-P). Niedostępne w prezentacji.

### Show Inspector and Hide Inspector {#inspector-command}

Pokazują lub ukrywają inspektor (Option-Command-I).

## Create menu {#create-menu}

### Worksheet {#create-worksheet}

Dodaje arkusz do modelu i go pokazuje.

### View {#create-view}

Dodaje kopię bieżącego widoku i go pokazuje. Niedostępne, gdy arkusz ma 16 widoków, oraz w prezentacji.

### Formula {#create-formula}

Rozpoczyna formułę dla zaznaczenia (Shift-Command-F). Niedostępne podczas wpisywania formuły. Zobacz [Pisanie formuły](04-formulas.md#writing-a-formula).

### Category {#create-category}

Dodaje kategorię, tak jak Edit > Add Category.

### Item Group {#create-item-group}

Grupuje zaznaczone elementy (Option-Command-G). Zobacz [Grupy](03-data.md#groups).

### Items… {#create-items}

Dodaje kilka elementów naraz. Dostępne tylko wtedy, gdy zaznaczona jest nazwa elementu. Zobacz [Dodawanie elementów](03-data.md#adding-items).

### Presentation {#create-presentation}

Dodaje pustą prezentację i ją pokazuje.

### Chart {#create-chart}

Tworzy wykres zaznaczenia w nowej prezentacji albo w wybranej przez ciebie, gdy model ma już prezentacje. Niedostępne, gdy zaznaczenie nie dałoby żadnej serii albo dałoby więcej niż 23 serie, oraz w prezentacji. Zobacz [Wykresy](08-presentations.md#charts).

### Hotview {#create-hotview}

Tworzy hotview zaznaczenia w nowej prezentacji albo w wybranej przez ciebie, gdy model ma już prezentacje. Niedostępne w prezentacji. Zobacz [Hotviewy](08-presentations.md#hotviews).

### Draw {#create-draw}

Wybiera narzędzie Line, Oval, Rectangle lub Text Block. Dostępne tylko w prezentacji. Zobacz [Rysowanie](08-presentations.md#drawing).

## Worksheet menu {#worksheet-menu}

### Add Group Summary… {#add-group-summary}

Dodaje podsumowanie do zaznaczonej grupy. Niedostępne, gdy grupa ma już podsumowanie. Zobacz [Podsumowania grup](03-data.md#group-summaries).

### Collapse Group and Expand Group {#collapse-expand-group}

Pokazują tylko podsumowanie zaznaczonej grupy albo z powrotem wszystkie jej składniki. Collapse Group wymaga grupy z podsumowaniem, która nie jest zwinięta; Expand Group – grupy zwiniętej.

### Ungroup Items {#ungroup-items}

Usuwa zaznaczone grupy i zostawia ich elementy. Niedostępne, gdy nie jest zaznaczona żadna grupa.

### Hide Items {#hide-items}

Ukrywa zaznaczone elementy w bieżącym widoku (Shift-Command-H). Niedostępne, gdy nie ma czego ukryć. Zobacz [Ukrywanie i pokazywanie elementów](03-data.md#hiding-items).

### Show Items {#show-items}

Pokazuje elementy ukryte między zaznaczonymi nazwami lub komórkami albo obok nich. Niedostępne, gdy takich nie ma.

### Show All {#show-all}

Pokazuje wszystkie ukryte elementy widoku. Niedostępne, gdy nic nie jest ukryte.

### Data Fill… {#data-fill-command}

Wypełnia zaznaczenie ciągiem wartości. Niedostępne, gdy zaznaczone są formuły lub kategoria. Zobacz [Data Fill](03-data.md#data-fill).

### Sort Items… {#sort-items-command}

Sortuje zaznaczone elementy. Dostępne, gdy zaznaczone są elementy lub ich nazwy, ale nie wtedy, gdy zaznaczone są tylko ich komórki. Zobacz [Sortowanie elementów](03-data.md#sorting-items).

### Check Formulas {#check-formulas}

Sprawdza niesprawdzone formuły (Command-K): zaznaczone albo wszystkie, gdy żadna nie jest zaznaczona. Dostępne tylko wtedy, gdy są wśród nich niesprawdzone formuły. Zobacz [Sprawdzanie formuł](04-formulas.md#checking-formulas).

### Mark Formulas and Mark Cells {#mark-formulas-cells}

Oznaczają formuły, które obliczają zaznaczone komórki, albo – gdy zaznaczona jest formuła – komórki, które ona oblicza (Shift-Command-M). Niedostępne, gdy zaznaczone są dwie formuły lub więcej. Zobacz [Oznaczanie komórek](04-formulas.md#marking-cells).

### Recalculate {#recalculate}

Przelicza wszystkie formuły (Command-=). Zobacz [Przeliczanie](04-formulas.md#recalculation).

### Add Page Break and Clear Page Break {#page-break-commands}

Wstawiają lub usuwają podziały stron za zaznaczeniem. Każde z nich jest dostępne tylko wtedy, gdy zaznaczenie na to pozwala. Zobacz [Podziały stron](09-printing.md#page-breaks).

### Edit Formats… {#edit-formats}

Otwiera listę kodów formatów. Niedostępne w prezentacji. Zobacz [Kody formatów](07-formats-and-styles.md#format-codes).

## Format menu {#format-menu}

### Bold, Italic, Underline, and Strikethrough {#emphasis}

Włączają lub wyłączają wyróżnienie zaznaczenia (Command-B, Command-I, Command-U; Strikethrough nie ma skrótu). W prezentacji zmieniają zaznaczone bloki tekstu.

### Font {#font-menu}

Show Fonts otwiera okno Fonts (Command-T). Family i Size ustawiają czcionkę zaznaczenia. W prezentacji w menu Format dostępne są tylko Bold, Italic, Underline i Strikethrough. Zobacz [Czcionki](07-formats-and-styles.md#fonts).

### Number Format {#number-format-menu}

Ustawia format liczbowy zaznaczenia. Zobacz [Formaty liczbowe](07-formats-and-styles.md#number-formats).

### Alignment {#alignment-menu}

Smart, Left, Center albo Right. Zobacz [Wyrównanie](07-formats-and-styles.md#alignment).

## Presentation menu {#presentation-menu}

### Bring to Front and Send to Back {#bring-send}

Umieszczają zaznaczone obiekty nad pozostałymi albo pod nimi (Option-Command-], Option-Command-[). Dostępne tylko wtedy, gdy zaznaczone są obiekty.

### Group and Ungroup {#group-objects}

Łączą zaznaczone obiekty w jeden albo rozdzielają grupę (Control-Command-G, Control-Shift-Command-G). Ungroup wymaga zaznaczonej grupy.

### Show Grid {#show-grid}

Pokazuje lub ukrywa siatkę na stronach.

### Align to Grid {#align-to-grid}

Sprawia, że obiekty przyciągają się do siatki. Zobacz [Siatka](08-presentations.md#grid).

## Window menu {#window-menu}

### Open in New Window {#open-in-new-window-command}

Otwiera w osobnym oknie widok lub prezentację pokazywaną w oknie, czyli tę zaznaczoną na pasku bocznym. Zobacz [Otwieranie widoku w innym oknie](06-views.md#open-in-new-window).

## Help menu {#help-menu}

### Functions Reference {#functions-reference}

Otwiera okno ze wszystkimi funkcjami, ich argumentami i opisem ich działania. Zobacz [Funkcje](05-functions.md).

### Open Sample Model {#open-sample-model}

Otwiera model przykładowy jako nowy, niezapisany dokument. Zobacz [Model przykładowy](13-files.md#sample-model).

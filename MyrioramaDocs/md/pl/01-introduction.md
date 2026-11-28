<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Wprowadzenie {#introduction}

Myriorama przechowuje twoją pracę w modelu: jednym dokumencie z rozszerzeniem `.myriorama`. Model zawiera jeden lub więcej arkuszy z twoimi danymi i formułami, widoki, które pokazują każdy arkusz, oraz prezentacje. Żeby zacząć, wybierz polecenie File > New. Żeby obejrzeć gotowy model, wybierz polecenie Help > Open Sample Model.

Nowy model ma jeden arkusz, `Worksheet1`, z jednym widokiem, `View1`, i jedną pustą linią w panelu formuł. Arkusz ma dwie kategorie: `Category A` w wierszach, z elementem `Item A1`, i `Category B` w kolumnach, z elementem `Item B1`. Zmień ich nazwy i dodaj elementy, żeby zbudować swoją tabelę. Co oznaczają te pojęcia, wyjaśnia rozdział [Pojęcia](02-concepts.md).

![Okno modelu z paskiem bocznym po lewej, panelem danych i panelem formuł pośrodku oraz inspektorem po prawej](images/01-model-window.png)

## Okno modelu {#the-model-window}

Każdy otwarty model ma własne okno; gdy otwierasz kilka modeli, otwierają się jako karty jednego okna. Tytuł okna to nazwa pliku; pod nim jest część modelu, którą okno pokazuje, np. `Worksheet1 · View1`, albo nazwa prezentacji.

### Pasek boczny {#sidebar}

Pasek boczny po lewej wymienia części modelu. W sekcji Worksheets arkusz z jednym widokiem zajmuje jeden wiersz, np. `Worksheet1 · View1`; arkusz z kilkoma widokami ma wiersz, który możesz rozwinąć, żeby zobaczyć widoki. W sekcji Presentations są prezentacje modelu, jeśli jakieś istnieją. Kliknij wiersz, żeby pokazać w oknie ten widok lub prezentację. Żeby pokazać lub ukryć pasek boczny, kliknij przycisk paska bocznego po lewej stronie paska narzędzi. Więcej: [Pasek boczny](11-windows.md#sidebar-list).

### Panel danych {#data-pane}

Panel danych pokazuje bieżący widok jako tabelę. Nazwy elementów kategorii wierszy biegną w dół po lewej stronie, nazwy elementów kategorii kolumn – wzdłuż górnej krawędzi, a komórki zawierają dane. Kafelki kategorii pokazują, która kategoria jest w wierszach, która w kolumnach, a która na stronach. Zobacz [Praca z danymi](03-data.md) i [Widoki](06-views.md).

### Panel formuł {#formula-pane}

Panel formuł, pod panelem danych, wymienia formuły arkusza, po jednej w linii. Numer linii to priorytet formuły. Żeby pokazać lub ukryć panel, wybierz polecenie View > Show Formula Pane albo View > Hide Formula Pane. Przeciągnij separator nad panelem, żeby zmienić jego wysokość; kliknij separator dwukrotnie, żeby zwinąć lub przywrócić panel. Zobacz [Formuły](04-formulas.md).

### Pasek stanu {#status-bar}

Pasek stanu u dołu okna pokazuje, od lewej do prawej:

- Nazwę zaznaczenia.
- Gdy okno pokazuje widok – czcionkę i format liczbowy zaznaczenia, jako menu podręczne, które je zmieniają.
- Wynik ostatniej czynności, np. ostrzeżenie. Gdy czynność można cofnąć, obok komunikatu pojawia się przycisk Undo.
- Przycisk z okrężnymi strzałkami, gdy komórki zależą od siebie nawzajem; kliknij go, żeby przejść do formuły, która to powoduje.
- Trójkąt ostrzegawczy, gdy niektóre formuły mają błędy lub ostrzeżenia; kliknij go, żeby przejść do pierwszej z nich.
- Przycisk Formula Overlap, gdy zaznaczona formuła ma wspólne komórki z innymi formułami.
- Przycisk Calc, który przelicza model. Gdy model jest przeliczany ręcznie, a wyniki są nieaktualne, przycisk jest wyróżniony.

### Pasek narzędzi {#toolbar}

Pasek narzędzi zawiera najczęściej używane polecenia w postaci ikon; przytrzymaj wskaźnik nad przyciskiem, żeby zobaczyć jego nazwę. Gdy okno pokazuje widok, pasek narzędzi ma przyciski New Formula, Add Item, Add Category, Group, Group Summary, Bold, Italic, Underline, Number Format, Hide Items, Show All, New View, Hotview i Inspector. Gdy okno pokazuje prezentację, pasek narzędzi ma narzędzia rysowania i polecenia dla obiektów. Zobacz [Pasek narzędzi](11-windows.md#toolbar-buttons).

### Inspektor {#inspector}

Inspektor, po prawej stronie okna, pokazuje ustawienia zaznaczenia. Żeby go pokazać, kliknij Inspector na pasku narzędzi albo wybierz polecenie View > Show Inspector. Dla widoku inspektor ma karty Style, View, Recalc i Notes; gdy zaznaczone są formuły albo wpisujesz formułę, ma zamiast nich karty Formulas, Recalc i Notes. Dla prezentacji ma karty Style, Chart, Page i Notes. Zobacz [Inspektor](11-windows.md#inspector-tabs).

## Cofanie zmian {#undo}

Możesz cofać zmiany treści i ustawień modelu. Wybierz polecenie Edit > Undo; menu podaje nazwę zmiany, np. Undo Add Item. Zaznaczanie, przechodzenie na inną stronę, pokazywanie innej części modelu, pokazywanie lub ukrywanie paneli i przeliczanie nie są zmianami, które się cofa.

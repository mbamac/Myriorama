<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Widoki {#views}

Widok porządkuje dane arkusza. Każdy arkusz ma jeden widok lub więcej; wszystkie widoki arkusza pokazują te same dane i formuły, ułożone na różne sposoby.

## Arkusze i widoki {#worksheets-and-views}

Pasek boczny wymienia arkusze i ich widoki. Arkusz z jednym widokiem zajmuje jeden wiersz, np. `Worksheet1 · View1`; arkusz z większą liczbą widoków ma wiersz, który można rozwinąć. Kliknij widok, żeby pokazać go w oknie.

- Żeby dodać arkusz, wybierz polecenie Create > Worksheet, kliknij + u dołu paska bocznego albo kliknij z klawiszem Control pustą część paska bocznego i wybierz New Worksheet. Nowy arkusz pojawia się w oknie.
- Żeby dodać widok, wybierz polecenie Create > View albo kliknij New View na pasku narzędzi. Nowy widok jest kopią pokazanego widoku, bez jego notatki, i pojawia się w oknie. Możesz też kliknąć z klawiszem Control widok lub arkusz na pasku bocznym i wybrać New View. Arkusz może mieć do 16 widoków.
- Żeby zmienić nazwę arkusza lub widoku, zaznacz go na pasku bocznym i naciśnij Return, kliknij go dwukrotnie albo kliknij go z klawiszem Control i wybierz Rename. Wpisz nazwę i naciśnij Return; naciśnij Esc, żeby anulować. W pojedynczym wierszu arkusza z jednym widokiem Return i dwukrotne kliknięcie zmieniają nazwę arkusza; kliknij wiersz z klawiszem Control i wybierz Rename Worksheet albo Rename View. Nazwy arkuszy i prezentacji muszą być niepowtarzalne w modelu, bez względu na wielkość liter; nazwy widoków muszą być niepowtarzalne tylko w obrębie swojego arkusza. Gdy nazwa jest zajęta, pasek stanu o tym informuje, a nazwa pozostaje otwarta do edycji.
- Żeby powielić arkusz z jego danymi, formułami, widokami i stylami, kliknij go z klawiszem Control i wybierz Duplicate Worksheet. Kopia dostaje nazwę od oryginału, np. `Sprzedaż Copy`.
- Żeby usunąć widok, zaznacz go na pasku bocznym i naciśnij Delete albo kliknij go z klawiszem Control i wybierz Delete. Usunięcie jedynego widoku arkusza usuwa arkusz. Żeby usunąć arkusz ze wszystkimi jego widokami, kliknij jego wiersz z klawiszem Control i wybierz Delete. Model zawsze zachowuje co najmniej jeden arkusz.

Żeby skopiować widok do nowego arkusza, zaznacz widok na pasku bocznym, wybierz polecenie Edit > Copy, a potem Edit > Paste. Nowy arkusz zawiera dane i formuły oryginału wraz ze skopiowanym widokiem; dostaje następną wolną nazwę, np. `Worksheet2`, a jego widok ma nazwę `View1`. Widok możesz wkleić także do innego modelu; formuły odwołujące się do arkuszy, których tamten model nie ma, pokazują błędy.

Gdy usuniesz widok lub arkusz, hotviewy i wykresy, które go pokazują, stają się obrazami. Zobacz [Hotviewy](08-presentations.md#hotviews).

## Wiersze, kolumny i strony {#rows-columns-and-pages}

Widok umieszcza każdą kategorię arkusza w jednym z trzech obszarów: wierszy, kolumn lub stron. Każda kategoria jest pokazana jako kafelek: kafelki stron i kolumn nad tabelą, kafelki wierszy pod nią. Obszar mieści do czterech kategorii; gdy obszar ma więcej niż jedną, kategoria zewnętrzna jest pierwsza, a kategorie wewnętrzne powtarzają się pod każdym jej elementem.

Żeby zmienić układ widoku:

- Przeciągnij kafelek kategorii do innego obszaru albo w inne miejsce jego obszaru.
- Kliknij kafelek z klawiszem Control i wybierz Move to Rows, Move to Columns albo Move to Pages – kafelek trafia na koniec tego obszaru.
- Kliknij kafelek z klawiszem Control i wybierz Move Earlier albo Move Later, żeby przesunąć go na zewnątrz albo do wewnątrz w jego obszarze.

Przeniesienie kafelka do pełnego obszaru jest odrzucane. Zmiana układu dotyczy tylko bieżącego widoku. Dane, formuły i pozostałe widoki się nie zmieniają.

## Strony {#pages}

Kategoria w obszarze stron pokazuje jeden element naraz. Obok jej kafelka są:

- Menu podręczne z elementami kategorii, do wyboru pokazywanej strony. Pojawia się, gdy w ustawieniach widoku włączone jest Page item names.
- Przyciski poprzedniej i następnej strony, do przejścia do elementu wcześniejszego lub późniejszego. Zatrzymują się na pierwszym i ostatnim elemencie.

Gdy panel danych ma fokus klawiatury, możesz też nacisnąć Option-Command-Strzałka w lewo albo Option-Command-Strzałka w prawo, żeby przejść do poprzedniej lub następnej strony zaznaczonego kafelka strony albo pierwszej kategorii stron.

## Ustawienia widoku {#view-settings}

Kliknij View w inspektorze, żeby zmienić to, co pokazuje bieżący widok. W sekcji In this view, show możesz włączyć lub wyłączyć:

| Ustawienie | Pokazuje | Domyślnie |
|---|---|---|
| Row item names | Nazwy elementów wierszy | Włączone |
| Column item names | Nazwy elementów kolumn | Włączone |
| Page item names | Menu podręczne każdej kategorii stron | Włączone |
| Item markers | Znaczniki w miejscach ukrytych elementów i zwiniętych grup | Włączone |
| Item grid lines | Linie między nazwami elementów | Włączone |
| Cell grid lines | Cienkie linie między komórkami; linie ustawione stylami zostają | Włączone |
| Worksheet grid | Siatkę poza tabelą, gdy w Settings włączone jest też Show worksheet grid (domyślnie wyłączone) | Włączone |
| Category tiles | Kafelki kategorii i obok nich kontrolki stron | Włączone |
| Page breaks | Linie w miejscach podziału drukowanych stron | Wyłączone |

Dalsze ustawienia:

- Row item layout – Block pokazuje po jednej kolumnie nazw dla każdej kategorii wierszy, a nazwy zewnętrzne obejmują wewnętrzne. Outline pokazuje jedną kolumnę, w której każda nazwa zewnętrzna ma własny wiersz nad wciętymi nazwami w jej obrębie.
- Apply styles to all views – gdy włączone, widok pokazuje style arkusza, wspólne dla wszystkich widoków. Gdy wyłączone, widok dostaje własną kopię stylów, którą możesz zmieniać bez zmiany innych widoków. Ponowne włączenie odrzuca własne style widoku. Zobacz [Formaty i style](07-formats-and-styles.md).
- Auto-mark calculating formulas – gdy włączone, zaznaczenie komórek oznacza formuły, które je obliczają. Zobacz [Oznaczanie komórek](04-formulas.md#marking-cells).

Zmiany ustawień widoku możesz cofnąć.

## Notatki {#notes}

Każdy widok ma notatkę. Kliknij Notes w inspektorze i pisz. Notatka zostaje zachowana, gdy klikniesz poza polem albo pokażesz inną część, i jest zapisywana razem z modelem. Notatka może mieć do 30 000 znaków.

## Otwieranie widoku w innym oknie {#open-in-new-window}

Żeby pracować z dwiema częściami modelu obok siebie, zaznacz widok lub prezentację na pasku bocznym i wybierz polecenie Window > Open in New Window, kliknij ją na pasku bocznym z klawiszem Command albo kliknij ją z klawiszem Control i wybierz Open in New Window. Część otwiera się we własnym oknie. Na pasku bocznym ikona okna oznacza części otwarte w innym oknie. Zmiany w każdym z okien trafiają do tego samego modelu, a Edit > Undo w każdym z nich je cofa. Dodatkowe okno zamyka się, gdy zamkniesz model.

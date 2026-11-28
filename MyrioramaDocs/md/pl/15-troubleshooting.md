<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Rozwiązywanie problemów {#troubleshooting}

Myriorama mówi, dlaczego czegoś nie zrobiła albo na co spojrzeć po zmianie. Większość komunikatów pojawia się na pasku stanu; gdy otwarte jest okno dialogowe, jego komunikaty pojawiają się w tym oknie. Gdy zmianę można cofnąć, obok komunikatu na pasku stanu pojawia się przycisk Undo. Ten rozdział wymienia komunikaty, ich przyczyny i to, co zrobić. W komunikatach poniżej wielokropek (…), w cudzysłowie lub bez, oznacza tekst, który wstawia Myriorama, np. nazwę, funkcję albo listę arkuszy.

## Nazwy {#name-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| The name “…” is already used by another item or category. | Nazwy używa kategoria albo element lub grupa w innym miejscu arkusza. | Wybierz inną nazwę. Elementy w różnych grupach tej samej kategorii mogą mieć tę samą nazwę. |
| A name can’t be empty. | Nazwa została wyczyszczona. | Wpisz nazwę albo naciśnij Esc. |
| A name can’t contain line breaks. | Nazwa zawiera podział wiersza. | Usuń podział wiersza. |
| The name “…” is already used by another worksheet. | Nazwy arkuszy muszą być niepowtarzalne. | Wybierz inną nazwę. |
| The name “…” is already used by another view of this worksheet. | Nazwy widoków muszą być niepowtarzalne w obrębie arkusza. | Wybierz inną nazwę. |
| Another part of the model is named “…”. | Tę nazwę ma już prezentacja albo – przy zmianie nazwy prezentacji – arkusz. | Wybierz inną nazwę. |

## Elementy i kategorie {#item-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| A category must keep at least one item. | Próba usunięcia wszystkich elementów kategorii. | Zostaw jeden element. Żeby usunąć kategorię, usuń wszystkie elementy poza jednym, a potem usuń kategorię. |
| Deleted 1 cell with data. / Deleted … cells with data. | Usunięte elementy lub grupa miały komórki z danymi. | Kliknij Undo, jeśli usunięcie było niezamierzone. |
| A worksheet can have at most 12 categories. | Arkusz ma 12 kategorii. | Użyj zamiast tego elementów istniejącej kategorii. |
| An area can hold at most 4 categories. | Obszar wierszy, kolumn lub stron ma już cztery kategorie. | Najpierw przenieś kategorię do innego obszaru. |
| A worksheet must keep at least one category. | Próba usunięcia ostatniej kategorii. | – |
| Delete all items but one before deleting the category. | Kategoria ma więcej niż jeden element. | Usuwaj jej elementy, aż zostanie jeden. |
| Rows and columns with data are not removed. | Przeciągnięcie wstecz nad elementami z danymi w siatce arkusza. | Jeśli chcesz je usunąć, najpierw wyczyść dane. |
| Drag to add or remove items | Podpowiedź, gdy wskaźnik jest nad siatką arkusza. | Zobacz [Dodawanie elementów](03-data.md#adding-items). |

## Grupy {#group-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| Only items next to each other in one group can be grouped. | Zaznaczone elementy nie sąsiadują ze sobą w jednej grupie. | Zaznacz ciąg sąsiednich elementów albo najpierw przenieś je obok siebie. |
| Groups can be nested at most 8 levels deep. | Nowa grupa byłaby dziewiątym poziomem. | Utwórz mniej poziomów grup. |
| A group summary can’t be moved into another group. | Próba przeniesienia podsumowania. | Przenieś zamiast tego pozostałe elementy. |
| Add a group summary before collapsing the group. | Zwijają się tylko grupy z podsumowaniem. | Najpierw wybierz Worksheet > Add Group Summary… |
| The group already has a summary. | Grupa ma najwyżej jedno podsumowanie. | – |
| Select the name of a group first. | Polecenie grupy wymaga zaznaczonej nazwy grupy. | Kliknij nazwę grupy. |

## Widoki i arkusze {#view-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| A model must keep at least one worksheet. | Próba usunięcia ostatniego arkusza. | – |
| A view must show at least one item of each category. | Ukrycie zostawiłoby w widoku kategorię bez elementów. | Ukryj mniej elementów. |
| A worksheet can have at most 16 views. | Arkusz ma 16 widoków. | Usuń niepotrzebny widok. |
| Hotviews and charts of the deleted view became pictures. | Usunięto widok albo arkusz pokazywany w prezentacjach. | Kliknij Undo, żeby odzyskać widok razem z działającymi hotviewami i wykresami. |

## Dane i obliczenia {#data-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| This value overrides a calculated value. | Wpisano wartość w komórce, którą liczy formuła. | Kliknij Undo, żeby przywrócić obliczoną wartość. |
| Pasted values cover calculated values. | Wklejone komórki są liczone przez formuły. | Kliknij Undo, jeśli chcesz zachować wyniki. |
| Filled values cover calculated values. | Data Fill wypełniło komórki liczone przez formuły. | Kliknij Undo, jeśli chcesz zachować wyniki. |
| Only the cells that fit in the worksheet were pasted. | Skopiowany blok jest większy niż miejsce od zaznaczenia. | Kliknij Undo, dodaj elementy i wklej ponownie albo wklej w innym miejscu. |
| Some cells were left out: the other categories have different numbers of items. | Wklejono elementy razem z ich komórkami, a pozostałe kategorie celu mają różne liczby elementów. | Sprawdź wklejone komórki albo kliknij Undo. |
| Copied cells can’t be pasted as items. Select a cell to paste cells. | Wklejono komórki lub formuły przy zaznaczonych nazwach elementów. | Zaznacz komórkę i wklej ponownie. |
| Start must be a number, a date or a time. (także Step, End) | Nie da się odczytać pola Data Fill. | Popraw pole. |
| To fill times, enter the step as a time, such as 0:30. | Start jest czasem, a Step nie. | Wpisz krok jako czas. |
| Item names can’t be filled with times. | Próba wypełnienia nazw elementów czasami. | Użyj liczb albo dat. |
| A geometric fill needs a start and a step other than 0. | Start albo Step ma wartość 0 przy Geometric. | Zmień Start albo Step. |
| Cells depend on each other in … | Formuły tworzą cykl w wymienionych arkuszach. To podpowiedź przycisku z okrężnymi strzałkami na pasku stanu. | Kliknij przycisk, żeby przejść do formuły; zobacz [Odwołania cykliczne](04-formulas.md#circular-references). |
| Some formulas have errors or warnings | Formuła ma stan Error albo Mismatch. To podpowiedź trójkąta ostrzegawczego na pasku stanu. | Kliknij trójkąt, żeby przejść do pierwszej takiej formuły. |
| Results are out of date | Przeliczanie jest ręczne, a dane się zmieniły. To podpowiedź wyróżnionego przycisku Calc. | Kliknij Calc. |

## Komunikaty o formułach {#formula-messages}

Te komunikaty pojawiają się pod linią formuły, gdy jej nie edytujesz. Gdy ustawienie Inline formula errors jest wyłączone, kliknij ikonę stanu linii, żeby zobaczyć komunikat na pasku stanu.

| Komunikat | Co zrobić |
|---|---|
| Nothing in this worksheet is named “…”. Did you mean “…”? | Popraw nazwę albo użyj podpowiedzianej. |
| More than one item is named “…”. Write it with its group, like … | Napisz nazwę razem z grupą, np. `Europa.Total`. |
| There is no function named “…”. | Popraw nazwę funkcji; zobacz [Funkcje](05-functions.md). |
| A closing parenthesis is missing. / There is an extra closing parenthesis. | Dopasuj do siebie nawiasy otwierające i zamykające. |
| A closing quotation mark is missing. / A closing apostrophe is missing. / A closing bracket is missing. | Dodaj znak zamykający. |
| Something is missing after “…”. | Dokończ formułę za tym miejscem. |
| This formula needs an equals sign. | Zapisz formułę jako `lewa strona = prawa strona`. |
| The left side of a formula must name items or cells. | Po lewej stronie umieść nazwy elementów, grup, kategorii albo komórek. |
| “…” can’t be used here. | Usuń albo przenieś to, co wymienia komunikat. |
| … needs 1 value. / … needs … values. / … needs at least 1 value. / … needs at least … values. / … needs … to … values. / … takes no values. | Podaj funkcji tyle argumentów, ile pokazuje jej sygnatura. |
| … needs a reference to cells as value …. | Dla tego argumentu podaj nazwę albo zakres, nie liczbę. |
| “…” and “…” are both in …; a reference can name only one item from each category. | Łącz tylko nazwy z różnych kategorii. |
| A formula can’t use both PREV and NEXT in the same category. | Użyj tylko jednego z nich. |
| PREV, NEXT and THIS can’t be used after In. | Usuń słowa pozycji z klauzuli In. |
| All position words in a formula must follow the same category. | Używaj słów pozycji z jedną kategorią albo grupą. |
| Only [THIS] or a position number can be used on the left side. | Zmień lewą stronę. |
| Position words can’t be used with another worksheet. | Usuń słowa pozycji z odwołań do innych arkuszy. |
| Put the worksheet name inside the function, like SUM(Retail::B). | Napisz `SUM(Detal::Sprzedaż)`, nie `Detal::SUM(Sprzedaż)`. |
| The two sides of this formula cover a different number of items; some cells may show Error or stay empty. | Spraw, żeby obie strony obejmowały te same elementy, albo zaakceptuj stan Mismatch. |
| These cells depend on each other; results are found by repeating the calculation. | Zobacz [Odwołania cykliczne](04-formulas.md#circular-references). |

## Formaty {#format-messages}

Te komunikaty pojawiają się w oknie dialogowym Formats. Zobacz [Kody formatów](07-formats-and-styles.md#format-codes).

| Komunikat | Co zrobić |
|---|---|
| This format is already in the list. | Użyj formatu z listy. |
| This format can’t be used. | Popraw kod. |
| A format can have at most three sections. | Usuń nadmiarowe średniki. |
| A backslash must be followed by a character. | Dodaj znak albo usuń ukośnik wsteczny. |
| The quotation mark isn’t closed. | Dodaj cudzysłów zamykający. |

## Pliki {#file-messages}

| Komunikat | Przyczyna | Co zrobić |
|---|---|---|
| This model was made with a newer version of Myriorama. | Plik pochodzi z nowszej wersji; mówi o tym okno z komunikatem. | Otwórz go w nowszej wersji. |
| This file isn’t a Myriorama model or is damaged. | Nie da się odczytać pliku. | Otwórz wcześniej zapisaną kopię, jeśli ją masz. |
| The file can’t be opened. | Import Text nie może odczytać pliku; mówi o tym pasek stanu. | Sprawdź, czy plik istnieje i czy możesz go czytać. |
| The file can’t be read in this encoding. | Wybrane kodowanie nie pasuje do pliku; okno dialogowe Import Text mówi o tym pod podglądem. | Wybierz inne kodowanie albo Automatic. |
| The file is empty. | Plik tekstowy nie zawiera danych; mówi o tym okno dialogowe Import Text. | Wybierz inny plik. |
| Some item names were changed to keep them unique. | Nazwy w importowanym pliku powtarzają się albo są puste; komunikat pojawia się w oknie nowego modelu lub arkusza. | Sprawdź elementy o zmienionych nazwach. |
| The text file couldn’t be saved. | Export Text nie zdołało zapisać pliku. | Wybierz inne miejsce albo inną nazwę. |

## Wykresy {#chart-messages}

| Komunikat | Co zrobić |
|---|---|
| A scatter chart needs two series. | Pojawia się na wykresie. Utwórz wykres z danych z dwiema seriami albo wybierz inny typ wykresu. |
| Select one chart to change it. | Pojawia się na karcie Chart. Zaznacz jeden wykres. |

## Inne komunikaty i podpowiedzi {#hints}

| Tekst | Gdzie i kiedy | Znaczenie |
|---|---|---|
| Overlaps formula … / Overlaps formulas … | Pod linią formuły, gdy Overlap info ma wartość On albo Audit | Formuły o podanych numerach liczą część tych samych komórek z niższym priorytetem. |
| Overlapped by formula … / Overlapped by formulas … | Pod linią formuły, gdy Overlap info ma wartość On albo Audit | Formuły o podanych numerach wygrywają w części komórek tej formuły. |
| Values entered over results: … (and … more) | Pod linią formuły, gdy Overlap info ma wartość Audit | Komórki, w których wpisane wartości przykrywają wyniki formuły. |
| Click to change formula priority | Podpowiedź przycisku Formula Overlap | Zobacz [Priorytet i nakładanie się](04-formulas.md#priority-and-overlap). |
| Click a cell or a name of another category for the sort key; Esc goes back. | Pasek stanu, po kliknięciu Choose in Grid w oknie dialogowym Sort Items | Kliknij w tabeli, żeby wybrać klucz. |
| Width: …, Height: …, Hide | Pasek stanu, gdy przeciągasz krawędź nazwy elementu | Nowy rozmiar; Hide oznacza, że element zostanie ukryty. |
| Drag to draw a line. (an oval, a rectangle, a text block) | Prezentacja, gdy wybrane jest narzędzie rysowania | Przeciągnij na stronie. |
| View not found | W hotview, którego widoku brakuje | Widoku tego hotview nie ma. |
| Values calculated by formulas aren’t shown. | Podgląd Quick Look | Liczenie trwało dłużej niż 2 sekundy. Otwórz model w programie Myriorama, żeby zobaczyć wartości. |
| Only part of this view fits on the page. | Podgląd Quick Look | Tabela jest większa niż strona podglądu. |

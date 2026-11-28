<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pojęcia {#concepts}

Myriorama nazywa dane według tego, co znaczą, a nie według tego, gdzie stoją. Ten rozdział objaśnia pojęcia, których używa reszta pomocy.

## Model {#model}

Model to jeden dokument programu Myriorama. Zawiera arkusze, prezentacje, ustawienia modelu i zdefiniowane przez ciebie formaty liczbowe. Każdy model jest zapisywany jako jeden plik z rozszerzeniem `.myriorama`. Zobacz [Pliki](13-files.md).

## Arkusz {#worksheet}

Arkusz zawiera jeden zestaw danych: swoje kategorie, elementy, komórki, formuły i widoki. Model ma co najmniej jeden arkusz; nowy model zaczyna się od arkusza `Worksheet1`. Żeby dodać arkusz, wybierz polecenie Create > Worksheet. Arkusze są wymienione na pasku bocznym. Formuły mogą korzystać z danych innego arkusza; zobacz [Odwołania do innych arkuszy](04-formulas.md#other-worksheets).

## Kategoria {#category}

Kategoria to lista powiązanych elementów, na przykład miesięcy, produktów lub regionów. Arkusz ma co najmniej jedną i co najwyżej 12 kategorii. Kategoria zawsze ma co najmniej jeden element. Nowe kategorie dostają nazwy domyślne, takie jak `Category A` i `Category B`; litera zostaje przy kategorii po zmianie jej nazwy i jest używana w nazwach domyślnych jej elementów. Żeby dodać kategorię, wybierz polecenie Create > Category. Zobacz [Dodawanie kategorii](03-data.md#adding-categories).

## Element {#item}

Element to jeden składnik kategorii, na przykład `Styczeń` w kategorii `Miesiące`. Elementy są nazwami wierszy i kolumn tabeli. Nazwy elementów:

- Nie mogą być puste ani zawierać podziałów wiersza. Spacje na początku i na końcu są usuwane.
- Muszą się różnić od nazw kategorii, od elementów i grup innych kategorii oraz od innych elementów i grup w tej samej grupie. Elementy w różnych grupach jednej kategorii mogą mieć tę samą nazwę. Wielkość liter nie ma znaczenia przy porównywaniu nazw, ale litery ze znakami diakrytycznymi różnią się od liter bez nich.

Elementy dodane bez nazwy dostają nazwy domyślne, takie jak `Item A1`, `Item A2`. Numer rośnie dalej, gdy usuwasz elementy. Zobacz [Dodawanie elementów](03-data.md#adding-items).

## Grupa {#group}

Grupa to nazwany ciąg sąsiednich elementów jednej kategorii, na przykład `K1` dla elementów `Styczeń`, `Luty` i `Marzec`. Grupy mogą zawierać inne grupy, do ośmiu poziomów zagnieżdżenia. Grupa może mieć podsumowanie: element na końcu grupy, który oblicza sumę, średnią lub inną wartość z jej składników. Grupę z podsumowaniem możesz zwinąć, żeby pokazać tylko jej nazwę i podsumowanie. Zobacz [Grupy](03-data.md#groups).

## Komórka {#cell}

Komórka zawiera jedną wartość. Dla każdego połączenia po jednym elemencie z każdej kategorii arkusza istnieje jedna komórka. Nazwa komórki wymienia jej elementy rozdzielone dwukropkami, zaczynając od elementu kategorii utworzonej najpóźniej, na przykład `Item B1:Item A1`. Nazwa nie zmienia się, gdy przestawiasz widok. Pasek stanu pokazuje nazwę zaznaczonej komórki.

Komórka może zawierać liczbę, tekst, datę lub godzinę albo nic. Formuły mogą też wstawić do komórki `Error` (obliczenie się nie udało) lub `NA` (wartość jest niedostępna). Żeby wpisać je samodzielnie, wpisz `@ERR` lub `@NA`.

## Formuła {#formula}

Formuła oblicza komórki z innych komórek za pomocą nazw elementów, na przykład `Zysk = Sprzedaż - Koszty`. Formuły należą do arkusza, a nie do komórek: jedna formuła może wypełnić cały wiersz, kolumnę lub tabelę. Formuły arkusza są wymienione w panelu formuł; numer linii formuły jest jej priorytetem, więc gdy dwie formuły obliczają tę samą komórkę, wygrywa ta z wyższym numerem, niżej na liście. Wartość wpisana w komórkę zastępuje obliczony wynik. Każda formuła ma stan:

- Checked – formuła jest poprawna i liczy.
- Error – formuły nie da się zrozumieć, na przykład z powodu błędnie wpisanej nazwy; komunikat mówi, co jest nie tak.
- Mismatch – dwie strony formuły obejmują różną liczbę elementów.
- Circular – komórki obliczane przez formułę zależą od siebie nawzajem.
- Unchecked – formułę zmieniono przy wyłączonym automatycznym sprawdzaniu i nie jest liczona, dopóki jej nie sprawdzisz.

Zobacz [Formuły](04-formulas.md).

## Widok {#view}

Widok to jeden układ danych arkusza. Umieszcza każdą kategorię w jednym z trzech obszarów: wierszy, kolumn lub stron. Przeniesienie kafelka kategorii do innego obszaru przestawia tabelę bez zmiany danych. Arkusz może mieć do 16 widoków; każdy widok przechowuje własne zaznaczenie, ukryte elementy, ustawienia, notatkę oraz ustawienia strony i może mieć własne style. Zobacz [Widoki](06-views.md).

## Strona {#page}

Kategoria w obszarze stron pokazuje jeden element naraz, jak strony książki. Tabela pokazuje komórki tego elementu; żeby przejść do innych elementów, użyj strzałek obok kafelka kategorii. Zobacz [Strony](06-views.md#pages).

## Ukryte elementy {#hidden-items}

Widok może ukrywać elementy bez ich usuwania. Gdy w ustawieniach widoku włączone jest Item markers, znacznik na krawędzi nazw elementów pokazuje, gdzie są ukryte elementy; kliknij go dwukrotnie, żeby znów je pokazać. Element możesz ukryć w całym widoku albo tylko tam, gdzie występuje razem z określonymi elementami innej kategorii w tym samym obszarze. Widok zawsze pokazuje co najmniej jeden element każdej kategorii. Zobacz [Ukrywanie i pokazywanie elementów](03-data.md#hiding-items).

## Styl {#style}

Styl to wygląd komórek, nazw elementów i linii: format liczbowy, czcionka, kolory, obramowania i wyrównanie. Style zwykle należą do arkusza i obowiązują we wszystkich jego widokach. Gdy dla widoku wyłączysz Apply styles to all views, widok dostaje własną kopię stylów. Zobacz [Formaty i style](07-formats-and-styles.md).

## Format liczbowy {#number-format}

Format liczbowy określa, jak wartość wygląda w komórce, bez zmiany samej wartości, na przykład `1,234.50`, `$1,235` lub `3/14/26`. Separator dziesiętny, separator tysięcy i symbol waluty są zgodne z ustawieniami regionu. Zobacz [Formaty liczbowe](07-formats-and-styles.md#number-formats).

## Prezentacja {#presentation}

Prezentacja to zestaw stron, na których umieszczasz linie, owale, prostokąty, bloki tekstu, obrazy, hotviewy i wykresy. Prezentacje są wymienione na pasku bocznym pod nagłówkiem Presentations. Zobacz [Prezentacje](08-presentations.md).

## Hotview {#hotview}

Hotview to żywa kopia widoku lub jego części umieszczona w prezentacji. Gdy dane się zmieniają, hotview też się zmienia. Jeśli usuniesz widok albo jego arkusz, jego hotviewy i wykresy stają się obrazami, które zachowują ostatni wygląd. Zobacz [Hotviewy](08-presentations.md#hotviews).

## Wykres {#chart}

Wykres rysuje w prezentacji dane widoku lub jego części. Tak jak hotview, nadąża za danymi i staje się obrazem, gdy usuniesz jego widok albo arkusz. Zobacz [Wykresy](08-presentations.md#charts).

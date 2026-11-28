<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Budżet 3: Dodawanie wymiaru {#tutorial-budget-third-category}

W tej lekcji budżet dostaje trzecią kategorię, Osoba, żeby mieścił wydatki dwóch osób: Anny i Bartka. Potem przestawiasz tabelę bez zmiany żadnych danych. Zacznij od modelu Budżet z lekcji [Wpisywanie liczb](17-tutorial-budget-data.md).

## Dodaj kategorię {#budget-add-category}

Kategoria dodaje nowy wymiar do każdej komórki.

1. Kliknij dowolną komórkę tabeli, żeby żaden kafelek kategorii nie był zaznaczony.
2. Wybierz polecenie Create > Category. Na końcu wierszy pojawia się nowa kategoria z zaznaczoną nazwą.
3. Wpisz `Osoba` i naciśnij Return.

Obok kafelka Wydatek pojawia się nowy kafelek, Osoba, a każda nazwa wydatku ma teraz jeden własny wiersz o nazwie Item C1. Wszystkie wpisane liczby należą do Item C1.

## Nazwij osoby {#budget-name-people}

1. Kliknij dowolną nazwę wiersza Item C1.
2. Wpisz `Anna` i naciśnij Return.
3. Naciśnij Return. Za elementem Anna pojawia się nowy element z zaznaczoną nazwą.
4. Wpisz `Bartek` i naciśnij Return.

Każdy wydatek ma teraz dwa wiersze: Anna i Bartek. Wiersze Anny zawierają wpisane liczby. Wiersze Bartka są puste, z wyjątkiem wiersza Total, który pokazuje 0,00 PLN.

## Pokaż jedną osobę naraz {#budget-pages}

Kategoria w obszarze stron pokazuje naraz jeden swój element, jak strony książki.

1. Kliknij kafelek Osoba z klawiszem Control, żeby otworzyć jego menu podręczne, i wybierz Move to Pages. Tabela pokazuje teraz tylko liczby Anny. Obok kafelka Osoba są menu podręczne z napisem Anna oraz przyciski poprzedniej i następnej strony.
2. Kliknij przycisk następnej strony obok kafelka Osoba.

Menu podręczne pokazuje teraz Bartek, a tabela – stronę Bartka: pustą, z wyjątkiem wiersza Total.

## Wpisz liczby Bartka {#budget-ben-data}

Bartek dzieli z Anną czynsz i jedzenie, więc w jego budżecie są tylko transport i rozrywka.

1. Upewnij się, że menu podręczne obok kafelka Osoba pokazuje Bartek, a potem zaznacz sześć komórek wiersza Transport.
2. Wybierz polecenie Worksheet > Data Fill…, wpisz `80` w polu Start i `0` w polu Step, a potem kliknij przycisk Fill.
3. Zaznacz sześć komórek wiersza Rozrywka.
4. Wybierz polecenie Worksheet > Data Fill…, wpisz `120` w polu Start i `0` w polu Step, a potem kliknij przycisk Fill.

Wiersz Total Bartka pokazuje 200,00 PLN w każdym miesiącu. Podsumowanie grupy działa na każdej stronie bez nowej formuły.

## Obróć tabelę {#budget-pivot}

Kategorie możesz w każdej chwili przenosić między wierszami, kolumnami i stronami. Dane zostają te same; zmienia się tylko układ.

1. Kliknij kafelek Wydatek z klawiszem Control i wybierz Move to Columns.
2. Kliknij kafelek Miesiąc z klawiszem Control i wybierz Move to Rows. Miesiące biegną teraz w dół wierszami, a Czynsz, Jedzenie, Transport, Rozrywka i Total – w poprzek kolumnami.
3. Kliknij kafelek Osoba z klawiszem Control i wybierz Move to Columns.

Każda kolumna wydatku dzieli się teraz na Anna i Bartek, więc widzisz obie osoby obok siebie. Zamiast menu podręcznego możesz też przeciągnąć kafelek do innego obszaru.

## Co dalej {#budget-whats-next}

Model ma teraz trzy kategorie, a jego tabela była już układana na kilka sposobów. Więcej znajdziesz tu:

- [Praca z danymi](03-data.md) – więcej sposobów dodawania, grupowania, sortowania i ukrywania elementów.
- [Widoki](06-views.md) – kilka układów tych samych danych obok siebie.
- [Formaty i style](07-formats-and-styles.md) – czcionki, kolory i linie.

Następny samouczek, [Budowa modelu sprzedaży](19-tutorial-sales-model.md), korzysta z formuł, widoków i prezentacji z wykresem.

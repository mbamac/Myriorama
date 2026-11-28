<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 6: Drukowanie raportu {#tutorial-sales-printing}

W tej lekcji ustawiasz strony wydruku całej tabeli, umieszczasz Herbatę na osobnej stronie i zapisujesz strony jako plik PDF. Potem drukujesz prezentację. Zacznij od modelu Sprzedaż z lekcji [Prezentacja z wykresem](23-tutorial-sales-presentation.md).

## Ustaw strony {#sales-page-setup}

Każdy widok i każda prezentacja ma własne ustawienia strony. Cała tabela jest szersza niż strona w orientacji pionowej, więc wydrukuj ją w orientacji poziomej.

1. Na pasku bocznym kliknij Według produktu pod Sprzedaż.
2. Wybierz polecenie File > Page Setup…. Otwiera się okno dialogowe ustawień strony. Pola Myriorama są u dołu okna; jeśli są ukryte, kliknij trójkąt rozwijania obok nazwy Myriorama.
3. W polu Orientation kliknij przycisk orientacji poziomej.
4. W Content usuń zaznaczenie Formula pane, żeby drukowała się tylko tabela.
5. Zaznacz Center horizontally.
6. Kliknij Header/Footer….
7. Kliknij pole Footer i naciśnij Command-A.
8. Wpisz `{L}{V}{R}Strona {#} z {P}`.
9. Kliknij pusty fragment okna dialogowego, żeby zamknąć edytor nagłówka i stopki.
10. Kliknij OK.

Stopka każdej strony pokazuje teraz nazwę widoku po lewej, a po prawej numer strony z liczbą stron, na przykład Strona 1 z 2. Nagłówek zostaje domyślny: nazwa modelu na środku.

## Dodaj podział strony {#sales-page-break}

Myriorama sama dzieli dużą tabelę na strony. Możesz też wybrać, gdzie kończy się strona.

1. Kliknij nazwę wiersza Herbata. Zaznaczają się trzy wiersze produktu Herbata.
2. Wybierz polecenie Worksheet > Add Page Break.
3. Jeśli inspektor nie jest widoczny, wybierz polecenie View > Show Inspector.
4. Kliknij View u góry inspektora i zaznacz Page breaks.

Linia pod wierszem Przychód produktu Herbata pokazuje, gdzie kończy się pierwsza strona.

## Zapisz strony jako PDF {#sales-print-pdf}

Plik PDF przechowuje wydrukowane strony, żeby można je było udostępnić albo wydrukować później.

1. Wybierz polecenie File > Print…. Panel drukowania pokazuje podgląd pierwszej strony z wierszami produktu Herbata.
2. Obejrzyj w podglądzie drugą stronę: są na niej Kakao i Kawa.
3. W menu PDF u dołu panelu wybierz Save as PDF.
4. Wpisz nazwę `Sprzedaż według produktu`, wybierz folder i kliknij Save.

W folderze jest teraz dwustronicowy plik `Sprzedaż według produktu.pdf`. Żeby zamiast tego wydrukować na papierze, wybierz drukarkę w panelu drukowania i kliknij Print.

## Wydrukuj prezentację {#sales-print-presentation}

Prezentacja ma własne ustawienia strony, z domyślnym nagłówkiem i stopką.

1. Na pasku bocznym kliknij Raport.
2. Wybierz polecenie File > Print….

Podgląd pokazuje stronę prezentacji z tytułem, wykresem i tabelą oraz z domyślnym nagłówkiem i stopką. Kliknij Print albo zapisz ją jako PDF, tak jak wcześniej.

## Co dalej {#sales-whats-next}

Gotowy model ma formuły, grupy, dwa widoki, prezentację i wydrukowany raport. Żeby dowiedzieć się więcej, przeczytaj:

- [Formuły](04-formulas.md) – wszystkie reguły formuł, w tym klauzule `In` i pozycje takie jak `[PREV]`.
- [Funkcje](05-functions.md) – wszystkie funkcje, których możesz używać w formułach.
- [Prezentacje](08-presentations.md) – rysunki, obrazy i wszystkie ustawienia wykresów.
- [Drukowanie](09-printing.md) – każde pole Page Setup i wszystkie kody nagłówka i stopki.

Następny samouczek, [Import pliku CSV](25-tutorial-trip-import.md), wczytuje dane z pliku tekstowego i pracuje z datami.

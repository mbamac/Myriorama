<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Budżet 2: Wpisywanie liczb {#tutorial-budget-data}

W tej lekcji wypełniasz budżet, dodajesz sumę miesięczną i pokazujesz kwoty jako pieniądze. Zacznij od modelu Budżet z lekcji [Twój pierwszy model](16-tutorial-budget-first-model.md): cztery wiersze (Czynsz, Jedzenie, Transport, Rozrywka) i sześć kolumn (od Jan do Jun).

## Wypełnij wiersz jedną wartością {#budget-fill-rent}

Czynsz jest taki sam co miesiąc. Data Fill wpisuje go od razu do wszystkich sześciu komórek.

1. Kliknij komórkę, w której spotykają się Czynsz i Jan.
2. Kliknij z klawiszem Shift komórkę, w której spotykają się Czynsz i Jun. Zaznaczonych jest sześć komórek wiersza Czynsz.
3. Wybierz polecenie Worksheet > Data Fill….
4. Wpisz `1200` w polu Start i `0` w polu Step. Pole End zostaw puste.
5. Sprawdź, czy w polu Step type jest Linear, i kliknij przycisk Fill.

Każda komórka wiersza Czynsz pokazuje teraz 1200.


Tak samo wypełnij wiersz Transport:

1. Zaznacz sześć komórek wiersza Transport, od Jan do Jun.
2. Wybierz polecenie Worksheet > Data Fill…, wpisz `120` w polu Start i `0` w polu Step, i kliknij przycisk Fill.

Każda komórka wiersza Transport pokazuje teraz 120.

## Wypełnij wiersz ciągiem wartości {#budget-fill-food}

Jedzenie kosztuje co miesiąc trochę więcej. Krok 10 dodaje 10 z miesiąca na miesiąc.

1. Zaznacz sześć komórek wiersza Jedzenie, od Jan do Jun.
2. Wybierz polecenie Worksheet > Data Fill….
3. Wpisz `450` w polu Start i `10` w polu Step, i kliknij przycisk Fill.

Wiersz Jedzenie pokazuje teraz 450, 460, 470, 480, 490 i 500.

## Wpisz wartości {#budget-type-fun}

Rozrywka zmienia się z miesiąca na miesiąc, więc wpisz wartości ręcznie.

1. Kliknij komórkę, w której spotykają się Rozrywka i Jan.
2. Wpisz `200` i naciśnij Tab. Zaznaczona zostaje następna komórka: Rozrywka i Feb.
3. Wpisz `150` i naciśnij Tab.
4. W ten sam sposób wpisz `250`, `180` i `220`, naciskając Tab po każdej wartości.
5. Wpisz `300` i naciśnij Return.

Wiersz Rozrywka pokazuje teraz 200, 150, 250, 180, 220 i 300.

## Dodaj sumę {#budget-total}

Zgrupuj cztery wydatki i daj grupie sumę.

**Uwaga:** Jeśli w Myriorama > Settings… ustawienie Automatic group summary ma inną wartość niż None, nowa grupa dostaje to podsumowanie od razu po utworzeniu. W takim razie przed rozpoczęciem ustaw je na None albo – jeśli jest ustawione na Total – pomiń kroki 4 i 5.

1. Kliknij nazwę wiersza Czynsz, a potem kliknij z klawiszem Shift nazwę wiersza Rozrywka. Zaznaczone są cztery wiersze.
2. Wybierz polecenie Create > Item Group. Obok czterech wierszy pojawia się nazwa nowej grupy, zaznaczona do wpisywania.
3. Wpisz `Wydatki` i naciśnij Return.
4. Wybierz polecenie Worksheet > Add Group Summary….
5. Sprawdź, czy w polu Summary jest Total, i kliknij Add.

Pod wierszem Rozrywka pojawia się nowy wiersz, Total. Panel formuł pod tabelą pokazuje formułę `Wydatki.Total = GROUPSUM(Wydatki)`.

Wiersz Total pokazuje 1970, 1930, 2040, 1980, 2030 i 2120. Zmień dowolną liczbę w tabeli, a suma się dostosuje.

## Pokaż kwoty jako pieniądze {#budget-currency}

Format liczbowy zmienia wygląd wartości, a nie same wartości.

1. Kliknij puste pole w lewym górnym rogu tabeli, w miejscu, gdzie spotykają się nazwy wierszy i nazwy kolumn. Zaznaczone są wszystkie komórki.
2. Wybierz polecenie Format > Number Format > Currency.
3. Wybierz polecenie Format > Number Format > Thousands separator.

Komórki pokazują teraz kwoty w walucie twojego regionu, z dwoma miejscami po przecinku i separatorami tysięcy, np. 1.200,00 PLN.

## Cofnij zmianę {#budget-undo}

Zmiany w modelu można cofnąć.

1. Wybierz polecenie Edit > Undo Change Format albo naciśnij Command-Z. Separatory tysięcy znikają, a komórki pokazują kwoty takie jak 1200,00 PLN.
2. Wybierz polecenie Edit > Redo Change Format albo naciśnij Shift-Command-Z. Separatory wracają.

Masz teraz kompletny budżet jednego gospodarstwa domowego. W następnej lekcji, [Dodawanie wymiaru](18-tutorial-budget-third-category.md), dzielisz go między dwie osoby.

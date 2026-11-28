<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 2: Formuły na elementach {#tutorial-sales-formulas}

W tej lekcji wpisujesz liczby sprzedanych sztuk i ceny, a potem piszesz jedną formułę, która oblicza przychód każdego produktu w każdym kwartale. Zacznij od modelu Sprzedaż z lekcji [Budowa modelu sprzedaży](19-tutorial-sales-model.md).

## Wpisz liczby sprzedanych sztuk {#sales-units}

Wpisuj liczby sprzedanych sztuk po jednym produkcie naraz.

1. Kliknij komórkę na przecięciu Kawa, Sztuki i K1.
2. Wpisz `1200` i naciśnij Tab. Zostaje zaznaczona komórka K2.
3. Wpisz `1350`, naciśnij Tab, wpisz `1100`, naciśnij Tab, wpisz `1500` i naciśnij Return.
4. Kliknij komórkę na przecięciu Herbata, Sztuki i K1 i w ten sam sposób wpisz `800`, `760`, `900` i `950`, naciskając Tab między nimi i Return po ostatniej.
5. Kliknij komórkę na przecięciu Kakao, Sztuki i K1 i w ten sam sposób wpisz `400`, `380`, `520` i `610`.

| Produkt | K1 | K2 | K3 | K4 |
|---|---:|---:|---:|---:|
| Kawa | 1200 | 1350 | 1100 | 1500 |
| Herbata | 800 | 760 | 900 | 950 |
| Kakao | 400 | 380 | 520 | 610 |

## Wpisz ceny {#sales-prices}

Każdy produkt ma tę samą cenę przez cały rok.

1. Kliknij komórkę na przecięciu Kawa, Cena i K1, a potem kliknij z klawiszem Shift komórkę na przecięciu Kawa, Cena i K4.
2. Wybierz polecenie Worksheet > Data Fill…, wpisz `4,5` w polu Start i `0` w polu Step, a potem kliknij przycisk Fill.
3. W ten sam sposób wypełnij komórki Cena produktu Herbata wartością `3,2`, a produktu Kakao – wartością `3,8`.

**Uwaga:** Wpisuj liczby tak, jak zapisuje je twój region. W regionie, który używa kropki dziesiętnej, wpisz `4.5` zamiast `4,5`.

Wiersze Przychód są wciąż puste.

## Napisz formułę {#sales-revenue-formula}

W programie Myriorama formuła posługuje się nazwami elementów, nie adresami komórek. Jedna formuła oblicza wszystkie komórki Przychód.

1. Kliknij dowolną nazwę wiersza Przychód.
2. Wpisz `=`. W panelu formuł pod tabelą otwiera się nowa linia z tekstem `Przychód = `.
3. Wpisz `Sztuki * Cena` i naciśnij Return.

Wiersze Przychód pokazują teraz przychód każdego produktu w każdym kwartale, na przykład 5400 dla produktu Kawa w K1. Linia formuły pokazuje znacznik wyboru w kółku: formuła ma stan Checked. Zmień liczbę sztuk, a przychód od razu się dostosuje.

| Produkt | K1 | K2 | K3 | K4 |
|---|---:|---:|---:|---:|
| Kawa | 5400 | 6075 | 4950 | 6750 |
| Herbata | 2560 | 2432 | 2880 | 3040 |
| Kakao | 1520 | 1444 | 1976 | 2318 |

**Wskazówka:** Zamiast wpisywać nazwy, możesz je wskazywać. Gdy linia formuły jest otwarta, kliknij nazwę wiersza, na przykład Sztuki, żeby wstawić ją w miejscu kursora.

## Zobacz, które komórki oblicza formuła {#sales-mark-cells}

Oznaczanie pokazuje komórki, które oblicza formuła.

1. Spójrz na tabelę. Linia formuły jest wciąż zaznaczona, więc komórki Przychód są oznaczone kolorem oznaczania, domyślnie zielonym. Jeśli nie są, kliknij linię formuły `Przychód = Sztuki * Cena` w panelu formuł.
2. Kliknij komórkę Sztuki.

Oznaczenie znika, bo żadna formuła nie jest zaznaczona.

## Popełnij błąd {#sales-formula-error}

Myriorama sprawdza każdą formułę i mówi, co jest w niej nie tak.

1. Kliknij dwukrotnie linię formuły. Kursor przechodzi na koniec formuły.
2. Naciśnij cztery razy Delete, żeby usunąć `Cena`.
3. Wpisz `Cema` i naciśnij Return.

Linia pokazuje teraz czerwoną ikonę błędu, a komunikat pod nią brzmi: Nothing in this worksheet is named “Cema”. Did you mean “Cena”? Komórki Przychód są puste, bo formuła z błędem nie oblicza niczego.

## Popraw błąd {#sales-formula-fix}

1. Kliknij dwukrotnie linię formuły.
2. Naciśnij cztery razy Delete, wpisz `Cena` i naciśnij Return.

Formuła znowu ma stan Checked, a przychód wraca.

Model oblicza teraz swój przychód. W następnej lekcji, [Grupy i podsumowania](21-tutorial-sales-groups.md), dodasz sumę roczną.

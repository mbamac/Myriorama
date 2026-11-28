<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Podróż 2: Dodawanie dni {#tutorial-trip-days}

W tej lekcji podróż dostaje dwa kolejne dni, sumę dzienną i sumę narastającą dotychczasowych wydatków. Zacznij od modelu Podróż z lekcji [Import pliku CSV](25-tutorial-trip-import.md): pięć dni, od 4.05.2026 do 8.05.2026, w wierszach oraz Hotel, Posiłki, Transport i Muzea w kolumnach.

**Uwaga:** Ten samouczek zakłada polską kolejność daty, z dniem na początku, ustawioną w Ustawieniach systemowych > Ogólne > Język i region. W regionie, który zapisuje miesiąc na początku, daty, które wpisujesz, i nazwy nadawane przez Data Fill różnią się od pokazanych tutaj.

## Dodaj dwa dni {#trip-add-days}

Nowe elementy kontynuują serię zaznaczonej nazwy, ale data nie jest serią, którą Myriorama zna: po `8.05.2026` dodaje `8.05.2027`, czyli następną liczbę na końcu. Data Fill nadaje potem nowym elementom właściwe daty.

1. Kliknij nazwę wiersza 8.05.2026.
2. Wybierz polecenie Create > Items…, zamień liczbę w polu Number of items to create na `2` i kliknij Create. Pod 8.05.2026 pojawiają się dwa wiersze, 8.05.2027 i 8.05.2028, i są zaznaczone.
3. Wybierz polecenie Edit > Select Item Names, żeby Data Fill wypełniło nazwy, a nie komórki.
4. Wybierz polecenie Worksheet > Data Fill….
5. Wpisz `9.05.2026` w polu Start i `1` w polu Step, a w polu Step type wybierz By days.
6. Kliknij przycisk Fill.

Nowe wiersze mają teraz nazwy 9.05.2026 i 10.05.2026.

## Wpisz koszty nowych dni {#trip-new-costs}

1. Kliknij komórkę na przecięciu 9.05.2026 i Posiłki, a potem wpisz `35`. Naciśnij dwa razy Tab, wpisz `20` i naciśnij Return.
2. Kliknij komórkę na przecięciu 10.05.2026 i Posiłki, a potem wpisz `25`. Naciśnij Tab, wpisz `40` i naciśnij Return.

Wydatki 9.05.2026 to 35 na posiłki i 20 na muzea; 10.05.2026 – 25 na posiłki i 40 na transport.

## Dodaj sumę dzienną {#trip-daily-total}

Formuła z zakresem sumuje wydatki każdego dnia.

1. Kliknij nazwę kolumny Muzea i naciśnij Return. Za Muzea pojawia się nowa kolumna z zaznaczoną nazwą.
2. Wpisz `Razem` i naciśnij Return.
3. Wpisz `=`. W panelu formuł otwiera się nowa linia z tekstem `Razem = `.
4. Wpisz `SUM(Hotel .. Muzea)` i naciśnij Return.

Dwie kropki łączą pierwszy i ostatni element zakresu. Kolumna Razem pokazuje 230, 215, 235, 185, 90, 55 i 65.

## Dodaj sumę narastającą {#trip-running-total}

Suma narastająca dodaje sumę każdego dnia do sumy narastającej dnia poprzedniego. Pozycje w nawiasach kwadratowych, takie jak `[PREV]`, wskazują elementy według ich miejsca w kategorii.

1. Kliknij nazwę kolumny Razem i naciśnij Return.
2. Wpisz `Narastająco` i naciśnij Return.
3. Kliknij pustą ostatnią linię panelu formuł.
4. Wpisz `Narastająco:Dzień[THIS] = Narastająco:Dzień[PREV] + Razem:Dzień[THIS]` i naciśnij Return.

`Dzień[THIS]` to dzień obliczanej komórki, a `Dzień[PREV]` – dzień przed nim. Pierwszy dzień nie ma dnia przed sobą, więc jego suma narastająca to jego własna suma. Kolumna Narastająco pokazuje 230, 445, 680, 865, 955, 1010 i 1075: cała podróż kosztowała 1075.

Model ma teraz siedem dni z ich sumami. W następnej lekcji, [Budżet w innym arkuszu](27-tutorial-trip-budget.md), porównasz koszty z planem.

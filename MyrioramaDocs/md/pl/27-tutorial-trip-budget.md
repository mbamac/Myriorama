<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Podróż 3: Budżet w innym arkuszu {#tutorial-trip-budget}

Model może mieć kilka arkuszy, a formuły mogą używać komórek innego arkusza. W tej lekcji dodajesz arkusz z planowanym budżetem i porównujesz go z kosztami podróży. Zacznij od modelu Podróż z lekcji [Dodawanie dni](26-tutorial-trip-days.md).

## Dodaj arkusz {#trip-add-worksheet}

1. Wybierz polecenie Create > Worksheet. W oknie pojawia się nowy arkusz z wierszem o nazwie Item A1 i kolumną o nazwie Item B1, a pasek boczny pokazuje go jako wiersz zaczynający się od Worksheet2.
2. Na pasku bocznym kliknij wiersz zaczynający się od Worksheet2 i naciśnij Return. Otwiera się pole nazwy.
3. Naciśnij Command-A, wpisz `Budżet` i naciśnij Return.

Pasek boczny pokazuje teraz arkusze Podróż i Budżet.

## Nazwij wiersze {#trip-budget-rows}

Formuły dopasowują kategorie dwóch arkuszy według nazwy, a ich elementy według pozycji. Dlatego wiersze budżetu mają kategorię o nazwie Wydatek i te same elementy, w tej samej kolejności, co arkusz Podróż.

1. Kliknij kafelek Category A, wpisz `Wydatek` i naciśnij Return.
2. Kliknij nazwę wiersza Item A1, wpisz `Hotel` i naciśnij Return.
3. Naciśnij Return, wpisz `Posiłki` i naciśnij Return.
4. Naciśnij Return, wpisz `Transport` i naciśnij Return.
5. Naciśnij Return, wpisz `Muzea` i naciśnij Return.

## Nazwij kolumny {#trip-budget-columns}

1. Kliknij kafelek Category B, wpisz `Plan` i naciśnij Return.
2. Kliknij nazwę kolumny Item B1, wpisz `Planowane` i naciśnij Return.
3. Naciśnij Return, wpisz `Wydane` i naciśnij Return.
4. Naciśnij Return, wpisz `Pozostało` i naciśnij Return.

Budżet ma cztery wiersze, od Hotel do Muzea, i trzy kolumny: Planowane, Wydane i Pozostało.

## Wpisz plan {#trip-planned}

1. Kliknij komórkę na przecięciu Hotel i Planowane.
2. Wpisz `700` i naciśnij Strzałkę w dół. Zaznaczona jest komórka poniżej.
3. Wpisz `300`, naciśnij Strzałkę w dół, wpisz `150`, naciśnij Strzałkę w dół, wpisz `100` i naciśnij Return.

## Użyj drugiego arkusza {#trip-spent}

Żeby użyć komórek innego arkusza, napisz jego nazwę, a po niej dwa dwukropki. Wewnątrz funkcji nazwa arkusza trafia do nawiasów.

1. Kliknij nazwę kolumny Wydane.
2. Wpisz `=`. Panel formuł pokazuje `Wydane = `.
3. Wpisz `SUM(Podróż::Dzień)` i naciśnij Return.

Dla każdego wydatku formuła sumuje wszystkie dni tego wydatku w arkuszu Podróż: kategoria Wydatek jest w obu arkuszach, więc każdy wiersz bierze wydatek z tego samego miejsca w arkuszu Podróż, a `Dzień` oznacza wszystkie jego dni. Kolumna Wydane pokazuje 520, 285, 180 i 90.

## Oblicz, ile zostało {#trip-left}

1. Kliknij nazwę kolumny Pozostało.
2. Wpisz `=`. Panel formuł pokazuje `Pozostało = `.
3. Wpisz `Planowane - Wydane` i naciśnij Return.

Kolumna Pozostało pokazuje 180, 15, -30 i 10. Transport kosztował o 30 więcej, niż planowano.

Panel formuł pokazuje formuły arkusza widocznego w oknie: arkusz Budżet ma własne formuły, a Podróż zachowuje swoje dwie. W następnej lekcji, [Eksport i udostępnianie](28-tutorial-trip-export.md), pracujesz z oboma arkuszami obok siebie i eksportujesz budżet.

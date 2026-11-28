<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 1: Budowa modelu sprzedaży {#tutorial-sales-model}

W tym samouczku budujesz raport sprzedaży małego sklepu, który sprzedaje kawę, herbatę i kakao. Zapisujesz, ile sztuk każdego produktu sklep sprzedał w każdym kwartale i po jakiej cenie, formuła oblicza przychód, a wyniki pokazujesz na wykresie. Ta lekcja buduje pusty model z trzema kategoriami: Produkt, Kwartał i Miara.

## Utwórz model {#sales-create-model}

Zacznij od nowego, pustego modelu.

1. Wybierz polecenie File > New.

Otwiera się nowy dokument z jednym wierszem, Item A1, w kategorii Category A i jedną kolumną, Item B1, w kategorii Category B.

## Nazwij produkty {#sales-products}

Pierwsza kategoria zawiera produkty, które sprzedaje sklep.

1. Kliknij kafelek Category A, wpisz `Produkt` i naciśnij Return.
2. Kliknij nazwę wiersza Item A1, wpisz `Kawa` i naciśnij Return.
3. Naciśnij Return. Pod wierszem Kawa pojawia się nowy wiersz z zaznaczoną nazwą.
4. Wpisz `Herbata` i naciśnij Return.
5. Naciśnij Return, wpisz `Kakao` i naciśnij Return.

Wiersze mają teraz nazwy Kawa, Herbata i Kakao.

## Nazwij kwartały {#sales-quarters}

Druga kategoria zawiera cztery kwartały roku.

1. Kliknij kafelek Category B, wpisz `Kwartał` i naciśnij Return.
2. Kliknij nazwę kolumny Item B1, wpisz `K1` i naciśnij Return.
3. Wybierz polecenie Create > Items…, zastąp liczbę w polu Number of items to create liczbą `3` i kliknij Create.

Kolumny mają teraz nazwy K1, K2, K3 i K4: nowe elementy kontynuują serię zaznaczonej nazwy.

## Dodaj miary {#sales-measures}

Trzecia kategoria, Miara, zawiera to, co zapisujesz o każdym produkcie: sprzedane sztuki, cenę i przychód.

1. Kliknij dowolną komórkę tabeli, żeby żaden kafelek kategorii nie był zaznaczony.
2. Wybierz polecenie Create > Category. Na końcu wierszy pojawia się nowa kategoria z zaznaczoną nazwą.
3. Wpisz `Miara` i naciśnij Return.
4. Kliknij dowolną nazwę wiersza Item C1, wpisz `Sztuki` i naciśnij Return.
5. Naciśnij Return, wpisz `Cena` i naciśnij Return.
6. Naciśnij Return, wpisz `Przychód` i naciśnij Return.

Każdy produkt ma teraz trzy wiersze: Sztuki, Cena i Przychód. Tabela ma dziewięć wierszy i cztery kolumny, razem 36 komórek.

## Nazwij arkusz {#sales-worksheet-name}

Pasek boczny wymienia arkusze i widoki modelu. Arkusz z jednym widokiem zajmuje jeden wiersz, który pokazuje obie nazwy.

1. W pasku bocznym zaznacz wiersz Worksheet1 · View1.
2. Naciśnij Return. Otwiera się pole nazwy.
3. Naciśnij Command-A, wpisz `Sprzedaż` i naciśnij Return.

Wiersz pokazuje teraz Sprzedaż · View1.

## Zapisz model {#sales-save}

Zapisz model pod własną nazwą.

1. Wybierz polecenie File > Save.
2. Wpisz `Sprzedaż` w polu Save As, wybierz folder i kliknij Save.

Tytuł okna to teraz Sprzedaż. Pusty model jest gotowy. W następnej lekcji, [Formuły na elementach](20-tutorial-sales-formulas.md), wpiszesz sprzedaż, a formuła obliczy przychód.

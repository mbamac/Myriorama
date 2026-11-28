<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 3: Grupy i podsumowania {#tutorial-sales-groups}

W tej lekcji grupujesz cztery kwartały w rok, dodajesz sumę roczną i decydujesz, która formuła oblicza komórkę, gdy chcą ją obliczać dwie formuły. Zacznij od modelu Sprzedaż z lekcji [Formuły na elementach](20-tutorial-sales-formulas.md).

## Zgrupuj kwartały {#sales-group-year}

**Uwaga:** Jeśli ustawienie Automatic group summary w Myriorama > Settings… ma wartość inną niż None, przed rozpoczęciem ustaw je na None albo, jeśli ma wartość Total, pomiń kroki 4 i 5.

1. Kliknij nazwę kolumny K1, a potem kliknij z klawiszem Shift nazwę kolumny K4. Cztery kolumny zostają zaznaczone.
2. Wybierz polecenie Create > Item Group. Nad czterema kolumnami pojawia się nazwa nowej grupy, zaznaczona do wpisania.
3. Wpisz `Rok` i naciśnij Return.
4. Wybierz polecenie Worksheet > Add Group Summary….
5. Sprawdź, czy Summary ma wartość Total, i kliknij Add.

Za kolumną K4 pojawia się nowa kolumna Total, a panel formuł ma drugą formułę: `Rok.Total = GROUPSUM(Rok)`.

## Odczytaj sumy {#sales-read-totals}

Kolumna Total sumuje cztery kwartały w każdym wierszu. W tabeli poniżej komórki Total każdego produktu są zestawione obok siebie:

| Produkt | Sztuki | Cena | Przychód |
|---|---:|---:|---:|
| Kawa | 5150 | 18 | 23175 |
| Herbata | 3410 | 12,8 | 10912 |
| Kakao | 1910 | 15,2 | 7258 |

Sztuki i przychód się zgadzają, ale suma czterech cen nic nie znaczy. Poprawisz to w następnej sekcji.

Suma przychodu się zgadza, bo komórki, w których spotykają się Przychód i Total, obliczają dwie formuły: `Przychód = Sztuki * Cena` (linia 1) i `Rok.Total = GROUPSUM(Rok)` (linia 2). Gdy formuły się nakładają, wygrywa ta o wyższym numerze linii, więc te komórki sumują przychód z kwartałów.

## Oblicz średnią cenę {#sales-average-price}

Roczna cena produktu to jego przychód podzielony przez liczbę sztuk. Mówi o tym formuła dla komórek Cena w kolumnie Total.

1. Kliknij pustą ostatnią linię panelu formuł.
2. Wpisz `Cena:Total = Przychód / Sztuki` i naciśnij Return.

Dwukropek łączy nazwy z różnych kategorii, więc `Cena:Total` oznacza komórki, w których spotykają się Cena i Total. Nowa formuła ma linię 3, więc w tych komórkach wygrywa z linią 2. Kolumna Total pokazuje teraz ceny 4,5; 3,2 i 3,8.

## Zobacz nakładanie się formuł {#sales-overlap}

Gdy formuły się nakładają, mówią o tym ich linie.

1. Spójrz na panel formuł: linia 1 mówi Overlapped by formula 2, linia 2 mówi Overlaps formula 1 i Overlapped by formula 3, a linia 3 mówi Overlaps formula 2.
2. Kliknij linię 3, żeby ją zaznaczyć, a potem kliknij Formula Overlap na pasku stanu.

Okno wyskakujące wymienia linię 3 i formuły, które mają z nią wspólne komórki. Przeciągnięcie uchwytu linii 3 w górę lub w dół zmieniłoby jej priorytet; naciśnij Esc, żeby zamknąć okno wyskakujące bez zmian.

## Zwiń rok {#sales-collapse}

Grupę z podsumowaniem można pokazać jako samo podsumowanie.

1. Kliknij nazwę kolumny Rok.
2. Wybierz polecenie Worksheet > Collapse Group. Pod nazwą Rok zostaje tylko kolumna Total, a znacznik pokazuje, że grupa jest zwinięta.
3. Wybierz polecenie Worksheet > Expand Group.

Kwartały wracają.

Model ma teraz sumy roczne. W następnej lekcji, [Widoki i przestawianie](22-tutorial-sales-views.md), tworzysz drugi widok tych samych danych.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 4: Widoki i przestawianie {#tutorial-sales-views}

Widok to jeden układ danych arkusza. W tej lekcji zostawiasz pełną tabelę w jednym widoku i tworzysz drugi widok, który pokazuje tylko przychód. Zacznij od modelu Sprzedaż z lekcji [Grupy i podsumowania](21-tutorial-sales-groups.md).

## Utwórz drugi widok {#sales-second-view}

Nowy widok powstaje jako kopia pokazywanego widoku.

1. Wybierz polecenie Create > View. W oknie pojawia się kopia widoku, View2. Na pasku bocznym pod wierszem Sprzedaż są teraz widoki View1 i View2.
2. Na pasku bocznym zaznacz View1 i naciśnij Return. Otwiera się pole nazwy.
3. Naciśnij Command-A, wpisz `Według produktu` i naciśnij Return.
4. Zaznacz View2 i naciśnij Return.
5. Naciśnij Command-A, wpisz `Przychód` i naciśnij Return.

Pasek boczny pokazuje teraz pod Sprzedaż widoki Według produktu i Przychód, a okno pokazuje Przychód.

## Pokaż jedną miarę naraz {#sales-measure-pages}

1. Kliknij kafelek Miara z klawiszem Control i wybierz Move to Pages. Tabela ma teraz jeden wiersz na każdy produkt, a menu podręczne obok kafelka Miara pokazuje Sztuki.
2. Wybierz Przychód z menu podręcznego obok kafelka Miara.

Tabela pokazuje przychód każdego produktu w każdym kwartale i sumę roczną.

## Ukryj produkt {#sales-hide-item}

Ukrywanie usuwa elementy z widoku, nie z modelu.

1. Kliknij nazwę wiersza Kakao.
2. Wybierz polecenie Worksheet > Hide Items. Wiersz Kakao znika z tego widoku, a znacznik pokazuje, gdzie był. Formuły nadal go liczą, a widok Według produktu nadal go pokazuje.
3. Wybierz polecenie Worksheet > Show All.

Wiersz Kakao wraca.

## Posortuj produkty {#sales-sort}

Sortowanie zmienia kolejność elementów we wszystkich widokach.

1. Kliknij nazwę wiersza Kawa, a potem kliknij nazwę wiersza Kakao z klawiszem Shift. Trzy produkty są zaznaczone.
2. Wybierz polecenie Worksheet > Sort Items….
3. W Sort by zaznacz Item names. Order ma już wartość Ascending.
4. Kliknij Sort.

Wiersze to teraz Herbata, Kakao i Kawa.

## Napisz notatkę {#sales-note}

Każdy widok ma notatkę na twoje uwagi.

1. Wybierz polecenie View > Show Inspector.
2. Kliknij Notes u góry inspektora.
3. Kliknij pole notatki i wpisz `Przychód według produktu, przed podatkiem.`
4. Kliknij komórkę tabeli.

Notatka jest przechowywana razem z widokiem Przychód.

## Przełączaj między widokami {#sales-switch-views}

1. Na pasku bocznym kliknij Według produktu. Okno znów pokazuje pełną tabelę, ze wszystkimi trzema miarami w wierszach. Produkty są w nowej kolejności – Herbata, Kakao i Kawa – bo sortowanie zmienia każdy widok. Notatka widoku Przychód nie jest tu pokazywana; każdy widok ma własną.
2. Kliknij Przychód na pasku bocznym.

Okno znów pokazuje widok przychodu.

Model ma teraz dwa widoki tych samych danych. W następnej lekcji, [Prezentacja z wykresem](23-tutorial-sales-presentation.md), umieszczasz przychód na stronie.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Sprzedaż 5: Prezentacja z wykresem {#tutorial-sales-presentation}

Prezentacja układa na stronach do wydrukowania aktualizowane na bieżąco wykresy, tabele i tekst. W tej lekcji tworzysz jednostronicowy raport z wykresem przychodu, tabelą i tytułem. Zacznij od modelu Sprzedaż z lekcji [Widoki i przestawianie](22-tutorial-sales-views.md), z pokazanym widokiem Przychód.

## Utwórz wykres {#sales-create-chart}

Wykres rysuje zaznaczone komórki widoku: każdy wiersz staje się serią.

1. Sprawdź, czy menu podręczne obok kafelka Miara pokazuje Przychód.
2. Kliknij komórkę na przecięciu Herbata i K1, a potem kliknij z klawiszem Shift komórkę na przecięciu Kawa i K4. Zaznaczonych jest 12 komórek: trzy produkty na cztery kwartały.
3. Wybierz polecenie Create > Chart.

Model nie miał jeszcze prezentacji, więc Myriorama tworzy prezentację Presentation1 i pokazuje ją w oknie. Wykres jest wykresem słupkowym z tytułem Przychód, od nazwy jego widoku, z jedną serią dla każdego produktu i kwartałami wzdłuż dolnej krawędzi. Jest zaznaczony, w lewym górnym rogu strony, a sekcja Presentations paska bocznego wymienia Presentation1.

## Zrób miejsce u góry {#sales-move-chart}

Przesuń wykres w dół, żeby zostawić nad nim miejsce na tytuł.

1. Przy zaznaczonym wykresie naciśnij sześć razy Shift-Strzałka w dół. Każde naciśnięcie przesuwa wykres o 10 punktów w dół.

## Nazwij prezentację {#sales-name-presentation}

1. Na pasku bocznym zaznacz Presentation1 i naciśnij Return. Otwiera się pole nazwy.
2. Naciśnij Command-A, wpisz `Raport` i naciśnij Return.

Sekcja Presentations paska bocznego wymienia teraz Raport.

## Zmień tytuł wykresu {#sales-chart-title}

1. Kliknij wykres, żeby go zaznaczyć, a potem naciśnij Return. Na wykresie otwiera się pole z tytułem Przychód.
2. Naciśnij Command-A, wpisz `Przychód według kwartałów` i naciśnij Return.

Wykres pokazuje teraz tytuł Przychód według kwartałów.

## Zmień typ wykresu {#sales-chart-type}

1. Przy zaznaczonym wykresie wybierz polecenie View > Show Inspector, jeśli inspektor nie jest pokazany.
2. Kliknij Chart u góry inspektora.
3. W polu Type kliknij Line. Wykres rysuje teraz jedną linię dla każdego produktu.
4. W polu Type kliknij Bar.

Wykres znowu pokazuje słupki.

## Dodaj tabelę {#sales-hotview}

Hotview pokazuje widok albo jego część w prezentacji i zmienia się, gdy zmieniają się dane.

1. Na pasku bocznym kliknij Przychód pod arkuszem Sprzedaż.
2. Kliknij puste pole w lewym górnym rogu tabeli. Zaznaczone są wszystkie komórki.
3. Wybierz polecenie Create > Hotview.
4. W oknie dialogowym Add Hotview wybierz Raport w polu Add to i kliknij Add. Okno znowu pokazuje prezentację Raport, a hotview jest zaznaczony w lewym górnym rogu strony, na wierzchu wykresu.
5. Przeciągnij hotview na pustą część strony, pod wykres.

Strona ma teraz wykres, a pod nim tabelę przychodu.

## Dodaj blok tekstu z tytułem {#sales-text-block}

1. Kliknij Text Block na pasku narzędzi.
2. Przeciągnij przez puste miejsce nad wykresem, żeby narysować szeroki blok.
3. Wpisz `Raport sprzedaży` i kliknij pustą część strony.

Strona pokazuje tekst Raport sprzedaży nad wykresem.

## Zobacz, jak prezentacja nadąża za danymi {#sales-live}

Wykresy i hotviewy pokazują bieżące dane swojego widoku.

1. Na pasku bocznym kliknij Według produktu pod arkuszem Sprzedaż.
2. Kliknij komórkę na przecięciu Kawa, Sztuki i K1, wpisz `1300` i naciśnij Return. Przychód dla Kawy w K1 zmienia się na 5850.
3. Na pasku bocznym kliknij Raport.

W serii Kawa na wykresie słupek K1 jest teraz wyższy, a hotview pokazuje 5850.

Raport jest gotowy. W następnej lekcji, [Drukowanie raportu](24-tutorial-sales-printing.md), drukujesz widok i prezentację.

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pliki {#files}

## Modele {#models}

Model jest zapisywany jako jeden plik z rozszerzeniem `.myriorama`, typu Myriorama Model. Plik zawiera arkusze z ich danymi, formułami, widokami i stylami; prezentacje; ustawienia modelu; twoje kody formatów; zaznaczenie i stronę pokazywaną w każdym widoku oraz widok używany ostatnio. Wyniki formuł nie są przechowywane; Myriorama oblicza je przy otwarciu modelu.

Używaj standardowych poleceń menu File: New, Open, Open Recent, Close, Save, Duplicate, Rename, Move To i Revert To. macOS zachowuje zmiany w trakcie pracy i przechowuje wcześniejsze wersje; żeby wrócić do jednej z nich, wybierz File > Revert To > Browse All Versions. Każdą zmianę można cofnąć poleceniem Edit > Undo.

Gdy pliku nie da się otworzyć, komunikat podaje przyczynę:

- This model was made with a newer version of Myriorama. – Otwórz go nowszą wersją.
- This file isn’t a Myriorama model or is damaged. – Otwórz kopię zapisaną wcześniej, jeśli ją masz.

## Model przykładowy {#sample-model}

Wybierz Help > Open Sample Model, żeby otworzyć gotowy model jako nowy, niezapisany dokument. Ma jeden arkusz, Travel, z kategoriami Travel, Hours i Country, widokami Full Report i View2, grupą z podsumowaniem oraz formułami, które możesz badać i zmieniać. Twoje zmiany nie wpływają na model przykładowy; żeby je zachować, zapisz model pod własną nazwą.

## Import tekstu {#importing-text}

Możesz wczytać dane z pliku tekstowego, w którym pola są rozdzielone tabulatorami, przecinkami, średnikami, spacjami albo innym znakiem, na przykład z pliku wyeksportowanego z innego programu do arkuszy kalkulacyjnych.

1. Wybierz File > Import Text….
2. Wybierz plik tekstowy, CSV albo TSV i kliknij Open.
3. W oknie dialogowym Import Text ustaw opcje. Podgląd pokazuje pierwsze 10 wierszy i 50 kolumn tak, jak zostaną wczytane.
4. Kliknij Import.

Opcje:

- Import as – New model otwiera dane w nowym modelu; Worksheet in current model dodaje arkusz do modelu.
- Use first row for item names i Use first column for item names – biorą nazwy elementów z pierwszego wiersza albo pierwszej kolumny zamiast danych. Myriorama zaznacza je, gdy plik wygląda tak, jakby miał tam nazwy.
- Delimiter – Tab, Comma, Semicolon, Space albo Other, ze znakiem wpisanym w polu obok listy. Other przyjmuje dokładnie jeden znak, inny niż cudzysłów. Dla plików `.csv` proponowany jest Comma, a dla plików `.tsv` – Tab. Przy Space ciąg spacji liczy się jako jeden separator.
- Encoding – Automatic, UTF-8, UTF-16, Windows Latin 1, ISO Latin 1, Mac OS Roman, DOS Latin 1 albo DOS Latin US. Automatic używa znacznika kolejności bajtów, gdy plik go ma, potem UTF-8, gdy plik jest poprawnym UTF-8, a w pozostałych przypadkach Windows Latin 1.

Myriorama ponownie proponuje ustawienia nazw elementów, gdy zmienisz separator albo kodowanie, więc ustaw je na końcu. Gdy plik jest pusty albo nie da się go odczytać w wybranym kodowaniu, okno dialogowe informuje o tym pod podglądem, a Import jest niedostępny. Gdy pliku w ogóle nie da się otworzyć, pasek stanu pokazuje The file can’t be opened.

Każdy wiersz pliku staje się elementem kategorii `Category A` w wierszach, a każde pole – elementem kategorii `Category B` w kolumnach. Pola w cudzysłowie zostają tekstem; pozostałe pola są wczytywane tak, jakby zostały wpisane, z formatem wynikającym z ich zawartości. Puste nazwy dostają nazwy domyślne, a powtórzone nazwy – numer, na przykład `Wschód 2`; pasek stanu pokazuje wtedy Some item names were changed to keep them unique. Myriorama zapamiętuje wybrany separator po kliknięciu Import.

## Eksport tekstu {#exporting-text}

1. Wybierz File > Export Text….
2. Ustaw opcje w oknie dialogowym Export Text i kliknij Export.
3. Wybierz nazwę i miejsce pliku, a następnie kliknij Save.

Opcje:

- Item names – zapisuje nazwy elementów kolumn jako pierwsze wiersze, a nazwy elementów wierszy jako pierwsze pola. Element w grupie jest zapisywany razem ze swoimi grupami, na przykład `Europa.Francja`, a w narożniku stoją nazwy kategorii wierszy.
- Formatted values – zapisuje wartości tak, jak pokazują je komórki; w przeciwnym razie wartości są zapisywane w pełnej postaci, a liczby w zapisie twojego regionu.
- View separator – wstawia pusty wiersz między stronami i widokami.
- Scope – Current view, czyli widok w tym oknie; Open views, czyli widoki tego arkusza otwarte w oknach; albo Entire model, czyli po jednym widoku z każdego arkusza: bieżący widok dla tego arkusza i pierwszy widok dla pozostałych. W prezentacji dostępne są tylko Open views i Entire model.
- Delimiter – Tab, Comma, Semicolon, Space albo Other.

Plik dostaje nazwę modelu, a dla modelu niezapisanego – Untitled, oraz rozszerzenie `.tsv` przy tabulatorach, `.csv` przy przecinkach i `.txt` w pozostałych przypadkach. Ukryte elementy są pomijane, a zwinięte grupy są zapisywane jako ich podsumowanie. Każda strona widoku jest zapisywana jako blok wierszy. Myriorama zapamiętuje twoje wybory z wyjątkiem Scope. Gdy pliku nie da się zapisać, pasek stanu pokazuje The text file couldn’t be saved; gdy anulujesz okno zapisu, okno dialogowe zostaje otwarte.

## Szybki przegląd {#quick-look}

W Finderze Szybki przegląd pokazuje model bez otwierania programu Myriorama. Naciśnij Spację na pliku `.myriorama`, żeby zobaczyć każdy widok jako stronę, zaczynając od widoku używanego ostatnio, a potem widoki wszystkich arkuszy w kolejności paska bocznego. Prezentacje nie są pokazywane. Gdy obliczanie trwa dłużej niż 2 sekundy, podgląd pomija wartości obliczane przez formuły i pokazuje Values calculated by formulas aren’t shown. Gdy widok nie mieści się na stronie, podgląd pokazuje Only part of this view fits on the page. Ikona pliku modelu pokazuje lewą górną część ostatniego widoku.

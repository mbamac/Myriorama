<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Podróż 1: Import pliku CSV {#tutorial-trip-import}

W tym samouczku śledzisz koszty wycieczki do miasta. Dane są najpierw w pliku tekstowym, tak jak wtedy, gdy pochodzą z innego programu. Ta lekcja przenosi je do Myriorama; następne lekcje dodają dni, sumy, budżet i eksport.

## Przygotuj plik tekstowy {#trip-make-file}

Plik ma jeden wiersz na każdy dzień, a koszty są w nim oddzielone przecinkami.

1. Otwórz TextEdit i wybierz polecenie Plik > Nowy.
2. Wybierz polecenie Format > Zamień na zwykły tekst.
3. Wpisz te wiersze dokładnie tak, jak poniżej:

   ```
   Dzień,Hotel,Posiłki,Transport,Muzea
   4.05.2026,140,45,20,25
   5.05.2026,140,60,15,0
   6.05.2026,120,50,35,30
   7.05.2026,120,40,10,15
   8.05.2026,0,30,60,0
   ```

4. Wybierz polecenie Plik > Zachowaj, wpisz nazwę `podróż`, wybierz folder i kliknij Zachowaj. TextEdit zachowuje plik jako `podróż.txt`.

## Zaimportuj plik {#trip-import}

1. W Myriorama wybierz polecenie File > Import Text…. Jeśli polecenie jest niedostępne, najpierw wybierz File > New; Import Text działa z otwartego okna.
2. Zaznacz `podróż.txt` i kliknij Open. Otwiera się okno dialogowe Import Text z podglądem danych.
3. W Import as wybierz New model.
4. W Delimiter wybierz Comma. Podgląd pokazuje teraz wartości w osobnych kolumnach.
5. Upewnij się, że Use first row for item names jest zaznaczone, a potem zaznacz Use first column for item names.
6. Kliknij Import.

Otwiera się nowy model. Jego wiersze to pięć dni, od 4.05.2026 do 8.05.2026, a kolumny to Hotel, Posiłki, Transport i Muzea. Słowo Dzień z pierwszego wiersza nie jest używane, bo stoi w miejscu, gdzie spotykają się nazwy wierszy i nazwy kolumn.

**Uwaga:** Myriorama zaznacza opcje nazw elementów, gdy plik wygląda tak, jakby miał nazwy. Daty w pierwszej kolumnie wyglądają jak liczby, więc Use first column for item names zaznaczasz sam.

## Nazwij kategorie {#trip-name-categories}

Zaimportowane kategorie mają nazwy domyślne.

1. Kliknij kafelek Category A, wpisz `Dzień` i naciśnij Return.
2. Kliknij kafelek Category B, wpisz `Wydatek` i naciśnij Return.

## Nazwij arkusz {#trip-worksheet-name}

Zaimportowany arkusz nazywa się Worksheet1. Jedna z dalszych lekcji odwołuje się do niego po nazwie, więc nadaj mu krótką.

1. W pasku bocznym kliknij wiersz Worksheet1 · View1 i naciśnij Return. Otwiera się pole nazwy.
2. Naciśnij Command-A, wpisz `Podróż` i naciśnij Return.

Wiersz brzmi teraz Podróż · View1.

## Zapisz model {#trip-save}

1. Wybierz polecenie File > Save.
2. Wpisz `Podróż` w polu Save As, wybierz folder i kliknij Save.

Model Podróż zawiera koszty pięciu dni w czterech rodzajach wydatków. W następnej lekcji, [Dodawanie dni](26-tutorial-trip-days.md), wydłużasz podróż o dwa dni.

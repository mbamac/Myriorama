<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Ustawienia {#settings}

Myriorama ma trzy poziomy ustawień: ustawienia programu, które dotyczą każdego modelu; ustawienia modelu, zapisywane z każdym modelem; oraz ustawienia widoku, zapisywane z każdym widokiem.

## Ustawienia programu {#app-settings}

Wybierz polecenie Myriorama > Settings… (Command-Przecinek). Wszystkie ustawienia są w panelu General. Kliknij Restore Defaults, żeby przywrócić wszystkim wartości domyślne.

![Panel General w ustawieniach programu Myriorama](images/12-settings.png)

| Ustawienie | Wartości | Domyślnie | Działanie |
|---|---|---|---|
| Appearance | System, Light, Dark | System | Wygląd okien programu Myriorama |
| Show worksheet grid | Włączone, wyłączone | Wyłączone | Pokazuje siatkę poza tabelą w widokach z włączonym ustawieniem Worksheet grid |
| Auto-format cells | Włączone, wyłączone | Włączone | Komórka w formacie General przyjmuje format tego, co w niej wpiszesz albo wkleisz |
| Replicate styles when adding items | Włączone, wyłączone | Włączone | Nowe elementy przyjmują style i rozmiar elementu, obok którego je dodajesz |
| Default font | System albo rodzina czcionek; rozmiar od 6 do 72 | System, 13 | Czcionka nowych modeli, nowych arkuszy, importowanych arkuszy i nowych obiektów w prezentacjach; istniejące arkusze zachowują swoją czcionkę |
| Monospace font | System Monospaced albo rodzina o stałej szerokości znaków; rozmiar od 6 do 72 | System Monospaced, 13 | Czcionka panelu formuł |
| Automatic group summary | None, Total, Average, Minimum, Maximum, Count, Standard Deviation, Custom | None | Podsumowanie, które dostaje każda nowa grupa |
| Overlap info for new models | Off, On, Audit | On | Ustawienie Overlap info nowych modeli |
| Units | Inches, Centimeters, Points, Picas | Centimeters w regionach, które używają systemu metrycznego, Inches w pozostałych | Jednostki marginesów i rozmiarów pokazywanych w czasie przeciągania |
| Sort numbers | First, Last | First | Czy liczby są sortowane przed tekstami, czy po nich w Worksheet > Sort Items… |
| Custom colors | Osiem kolorów | Biały, jasnoszary, szary, jasnożółty, jasnozielony, jasnoniebieski, jasnoróżowy, jasnopomarańczowy | Paleta menu kolorów |
| Marking color | Green albo wybrany kolor | Green | Kolor oznaczonych komórek i formuł |

### Auto-format cells {#auto-format-cells}

Gdy ustawienie Auto-format cells jest włączone, wpisanie `$1,200` w komórce w formacie General pokazuje wartość jako walutę, a wpisanie `25-Sep-93` pokazuje ją jako datę w tym formacie. Komórki, które mają już format liczbowy, zachowują go. Tekst wklejony z innego programu jest odczytywany tak samo. Zobacz [Wprowadzanie danych](03-data.md#entering-data).

### Custom colors {#custom-colors}

Osiem kolorów własnych pojawia się w menu kolorów karty Style (Text color, Fill color i Line color), na kartach Style i Chart prezentacji oraz w Marking color. Kliknij pole koloru w ustawieniach, żeby zmienić jeden z nich.

### Marking color {#marking-color}

Kolor oznaczania pokazuje, które komórki oblicza formuła i które formuły obliczają komórkę. Wybierz jeden z kolorów własnych albo użyj próbnika kolorów; kliknij Green, żeby wrócić do koloru domyślnego. Zobacz [Oznaczanie komórek](04-formulas.md#marking-cells).

## Ustawienia modelu {#model-settings}

Ustawienia modelu są zapisywane z modelem, a ich zmiany można cofnąć.

Na karcie Recalc inspektora:

| Ustawienie | Wartości | Domyślnie | Działanie |
|---|---|---|---|
| Recalculate | Automatically, Manually | Automatically | Czy formuły są przeliczane przy zmianie danych, czy tylko po kliknięciu Calc na pasku stanu albo wybraniu polecenia Worksheet > Recalculate; powrót do Automatically uaktualnia wyniki |
| Iterations | Od 1 do 32 767 | 1 | Ile razy są obliczane komórki, które zależą od siebie nawzajem |

Na karcie Formulas inspektora, pokazywanej zamiast Style i View, gdy formuła jest zaznaczona albo wpisywana:

| Ustawienie | Wartości | Domyślnie | Działanie |
|---|---|---|---|
| Auto-check formulas | Włączone, wyłączone | Włączone | Gdy jest wyłączone, wpisana albo wklejona formuła jest przechowywana bez sprawdzenia i nie jest obliczana, dopóki nie wybierzesz polecenia Worksheet > Check Formulas albo nie klikniesz jej ikony stanu |
| Inline formula errors | Włączone, wyłączone | Włączone | Czy komunikaty pojawiają się pod liniami formuł |
| Overlap info | Off, On, Audit | On | Co linie formuł mówią o nakładających się formułach |
| Auto-mark calculated cells | Włączone, wyłączone | Włączone | Czy zaznaczenie formuły oznacza jej komórki |

Zobacz [Formuły](04-formulas.md).

## Ustawienia widoku {#view-settings-list}

Ustawienia widoku są na karcie View inspektora i są zapisywane z każdym widokiem. Zobacz [Ustawienia widoku](06-views.md#view-settings).

## Ustawienia prezentacji {#presentation-settings}

Ustawienia prezentacji są na karcie Page inspektora i są zapisywane z każdą prezentacją. Zobacz [Strony](08-presentations.md#pages).

## Wprowadzanie tekstu {#text-input}

Domyślnie Myriorama wyłącza inteligentne cudzysłowy, inteligentne myślniki, zastępowanie tekstu, automatyczną korektę pisowni, automatyczne wstawianie kropki, automatyczne wielkie litery, uzupełnianie tekstu, wykrywanie łączy i danych, sprawdzanie pisowni oraz sprawdzanie gramatyki, ponieważ zmieniałyby formuły i nazwy.

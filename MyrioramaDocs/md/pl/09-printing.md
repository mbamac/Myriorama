<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Drukowanie {#printing}

Możesz wydrukować widok albo prezentację pokazaną w oknie. Każdy widok i każda prezentacja ma własne ustawienia strony, zapisywane razem z modelem.

## Ustawienia strony {#page-setup}

Wybierz polecenie File > Page Setup… (Shift-Command-P). Otwiera się systemowe okno dialogowe ustawień strony z dodanymi polami Myriorama. Rozmiar papieru, orientację i skalę (od 10% do 1000%) ustawiasz w polach systemu. Dla widoku Myriorama dodaje:

- Content – zaznacz Data pane, Formula pane albo oba, żeby wybrać, co się drukuje. Gdy zaznaczone są oba, Both panes on same page umieszcza formuły pod tabelą na jej ostatniej stronie, jeśli się tam mieszczą; w przeciwnym razie drukują się na osobnych stronach.
- Print item names on – All pages albo Top & left pages, które drukuje nazwy elementów tylko w pierwszym wierszu i pierwszej kolumnie stron.
- Page order – Left to right drukuje strony w poprzek każdego pasa wierszy, zanim przejdzie niżej; Top to bottom idzie w dół każdego pasa kolumn, zanim przejdzie w prawo.
- Margins – Top, Bottom, Left i Right, w jednostkach ustawionych w Settings. Każdy margines może mieć najwyżej połowę wysokości papieru (górny i dolny) albo jego szerokości (lewy i prawy). Domyślnie górny i dolny margines mają 1 cal, a boczne – pół cala.
- Center horizontally i Center vertically – umieszczają tabelę na środku strony.
- Fit to page – zmniejsza tabelę tak, żeby zmieściła się na jednej stronie, nie bardziej niż do 10%; nigdy jej nie powiększa. Gdy jest włączone, skala systemowa nie dotyczy tabeli.
- First page number – numer pierwszej strony, od 1 do 9999.
- Header/Footer… – otwiera edytor nagłówka i stopki.

Dla prezentacji dodawane są tylko marginesy (domyślnie pół cala z każdej strony) i Header/Footer…. Rozmiar jej stron to papier bez marginesów, a drukuje się tyle stron, ile ustawiono na karcie Page inspektora; skala systemowa skaluje to, co drukuje się na każdej stronie.

Kliknij OK, żeby zachować zmiany. Stanowią one jeden krok, który możesz cofnąć poleceniem Edit > Undo Change Page Setup.

## Nagłówki i stopki {#headers-and-footers}

Kliknij Header/Footer… w ustawieniach strony, żeby edytować nagłówek i stopkę. Nagłówki i stopki drukują się w górnym i dolnym marginesie; dbaj o to, żeby były na tyle małe, by się zmieściły. Wpisz tekst i wstaw kody przyciskami Insert:

| Przycisk | Kod | Drukuje |
|---|---|---|
| Page | `{#}` | Numer strony, liczony od First page number |
| Pages | `{P}` | Liczbę stron |
| Date | `{D}` | Datę wydruku |
| Time | `{T}` | Godzinę wydruku |
| View | `{V}` | Nazwę widoku; pusty dla prezentacji |
| Part | `{W}` | Nazwę arkusza albo prezentacji |
| Model | `{M}` | Nazwę modelu |
| File | `{N}` | Pełną ścieżkę pliku modelu; pusty dla modelu, który nie został zapisany |
| Left | `{L}` | Tekst po nim trafia do lewej |
| Center | `{C}` | Tekst po nim trafia na środek |
| Right | `{R}` | Tekst po nim trafia do prawej |

Bez kodu tekst trafia do lewej. Kod wyrównania dotyczy też kolejnych wierszy nagłówka albo stopki składających się z kilku wierszy.

Użyj Font i Size, żeby wstawić kod czcionki; wybierz Default w menu Font, żeby wstawić `{F}`, który przywraca czcionkę domyślną. `{F "Helvetica"}` ustawia rodzinę czcionek, `{F 12}` – rozmiar, a `{F B I U}` – pogrubienie, kursywę i podkreślenie. Menu Size podaje rozmiary od 8 do 24 punktów; możesz wpisać rozmiary od 4 do 96. Napisz `{{`, żeby wydrukować `{`. Domyślny nagłówek to `{C}{M}`, czyli nazwa modelu na środku; domyślna stopka to `{C}Page {#}`.

## Podziały stron {#page-breaks}

Myriorama sama dzieli dużą tabelę na strony. Żeby podzielić ją w wybranym przez siebie miejscu, zaznacz komórki albo nazwy elementów i wybierz polecenie Worksheet > Add Page Break: podział trafia pod ostatni zaznaczony wiersz i za ostatnią zaznaczoną kolumnę, ale nie za ostatni wiersz ani ostatnią kolumnę tabeli. Żeby usunąć podziały, zaznacz komórki albo nazwy i wybierz polecenie Worksheet > Clear Page Break, które usuwa podziały za każdym wierszem i każdą kolumną objętą zaznaczeniem.

Żeby zobaczyć, gdzie dzielą się strony, włącz Page breaks na karcie View inspektora. Dla prezentacji z więcej niż jedną stroną Show page breaks na karcie Page pokazuje przerywane linie między stronami.

## Drukowanie {#printing-pages}

Wybierz polecenie File > Print… (Command-P). Systemowy panel drukowania pokazuje podgląd stron. Gdy w widoku zaznaczone są komórki albo elementy, panel daje wybór Print: All albo Selection. Kliknij Print. Żeby zapisać strony jako PDF, użyj menu PDF u dołu panelu.

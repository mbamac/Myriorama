<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Formuły {#formulas}

Formuła oblicza komórki arkusza z innych komórek, posługując się nazwami elementów, grup i kategorii. Formuły należą do arkusza i są wymienione w panelu formuł; nie są przechowywane w komórkach.

## Pisanie formuły {#writing-a-formula}

1. Zaznacz komórki, nazwy elementów albo kategorię do obliczenia.
2. Naciśnij `=` lub `+`, kliknij New Formula na pasku narzędzi albo wybierz polecenie Create > Formula (Shift-Command-F).
3. W panelu formuł otwiera się nowa linia z nazwą zaznaczenia i znakiem `= `, na przykład `Zysk = `. Wpisz resztę formuły.
4. Naciśnij Return.

Myriorama sprawdza formułę po naciśnięciu Return i oblicza jej komórki. Żeby napisać formułę bez zaznaczenia, kliknij pustą ostatnią linię panelu formuł. Żeby zmienić formułę, kliknij dwukrotnie jej linię albo zaznacz ją i naciśnij F2. Naciśnij Esc, żeby opuścić linię bez zmian, a Option-Return, żeby zacząć nowy wiersz w długiej formule.

### Wskazywanie {#pointing}

W trakcie wpisywania formuły kliknij komórkę, nazwę elementu albo kafelek kategorii w panelu danych, żeby wstawić jej nazwę w miejscu kursora. Przeciągnij po komórkach, żeby wstawić zakres; kliknij komórkę z klawiszem Shift, żeby rozszerzyć wskazaną komórkę do bloku; kliknij z klawiszem Shift inną nazwę tej samej kategorii, żeby wskazać zakres elementów; kliknij z klawiszem Shift nazwę innej kategorii zaraz po wskazanej nazwie, żeby połączyć obie. Operatory `= + - * / ^ & < >` wpisane zaraz po wskazanej nazwie dostają spację z każdej strony.

### Pasek formuły {#formula-bar}

W trakcie wpisywania pasek formuły u góry panelu formuł ma przyciski symboli `=`, `+`, `-`, `*`, `/`, `^`, `:`, `.`, `,` i `( )` oraz przyciski:

- Functions… – otwiera listę funkcji do wyszukania i wstawienia. Zobacz [Funkcje](05-functions.md#using-functions).
- In – zaczyna klauzulę `In` na początku linii. Zobacz [Ograniczanie formuły](#in-clause).
- This, Next, Prev – wstawiają `[THIS]`, `[NEXT]` i `[PREV]`. Zobacz [Pozycje](#positions).

## Składnia formuły {#formula-syntax}

![Panel formuł modelu przykładowego z dwiema formułami; komórki zaznaczonej formuły są oznaczone w panelu danych](images/04-formula-pane.png)

Formuła ma lewą stronę, znak równości i prawą stronę:

```
Zysk = Sprzedaż - Koszty
```

Lewa strona wskazuje komórki, które formuła oblicza; prawa mówi, jak. Lewa strona musi wskazywać elementy, grupy, kategorie albo komórki; nie może być funkcją ani wartością. Formuła bez znaku równości nie jest przyjmowana.

### Nazwy {#names}

- Pisz nazwę tak, jak jest, łącznie ze spacjami: `Ten rok * 1.2`. Wielkość liter nie ma znaczenia.
- Nazwę zawierającą jeden ze znaków `= + * / ^ . [ ] : , ; ( ) & < > " '` albo znaki `//`, nazwę zaczynającą się cyfrą, spacją albo łącznikiem oraz nazwę ze spacjami na końcach ujmij w apostrofy: `'Sprzedaż/Wschód'`. Łącznik wewnątrz nazwy nie wymaga apostrofów: `Azja-Pacyfik`. Apostrof wewnątrz takiej nazwy napisz dwa razy.
- Nazwa grupy oznacza wszystkich jej członków; nazwa kategorii oznacza wszystkie jej elementy.
- Gdy członkowie różnych grup mają tę samą nazwę, napisz nazwę razem z jej grupą, oddzielając je kropką: `Europa.Total`. Grupę można też napisać razem z grupami zewnętrznymi: `Zewnętrzna.Wewnętrzna.Element`.
- Połącz dwukropkiem nazwy z różnych kategorii, żeby wskazać komórki na ich przecięciu: `Sprzedaż:Styczeń`. Każda kategoria może wystąpić tylko raz.

### Zakresy {#ranges}

Dwie nazwy połączone znakami `..` oznaczają wszystkie elementy od pierwszego do drugiego: `Styczeń .. Marzec`. Grupa na którymkolwiek końcu oznacza swojego pierwszego albo ostatniego członka.

### Pozycje {#positions}

Słowo albo liczba w nawiasach kwadratowych po nazwie kategorii albo grupy oznacza element według jego pozycji. Pozycja nie może następować po nazwie elementu.

- `[THIS]` – element obliczanej komórki.
- `[PREV]` i `[NEXT]` – element przed nim i po nim.
- `[FIRST]` i `[LAST]` – pierwszy i ostatni element.
- `[n]` – element na pozycji n, licząc od 1.
- Słowo może mieć przesunięcie: `[PREV-1]` to dwa elementy wstecz, `[NEXT+2]` – trzy elementy naprzód.

Na przykład w arkuszu z kategoriami `Konto` (elementy `Saldo`, `Wpływy`, `Wydatki`) i `Miesiąc` formuła `Saldo:Miesiąc[THIS] = Saldo:Miesiąc[PREV] + Wpływy:Miesiąc[THIS] - Wydatki:Miesiąc[THIS]` wylicza saldo narastająco. Po lewej stronie można użyć tylko `[THIS]` i numerów pozycji. Formuła nie może użyć zarówno `PREV`, jak i `NEXT` w tej samej kategorii, a wszystkie słowa pozycji w formule muszą dotyczyć tej samej kategorii albo grupy. Słów pozycji nie można użyć w klauzuli `In`, na końcach zakresu ani z innym arkuszem; numerów pozycji można użyć na końcach zakresu.

### Ograniczanie formuły klauzulą In {#in-clause}

Klauzula `In` na początku formuły, po której następuje przecinek albo średnik, ogranicza komórki, które formuła oblicza:

```
In Europa, Total = SUM(Samoloty .. Samochody)
```

Ta formuła oblicza `Total` tylko w komórkach `Europa`.

### Wartości i operatory {#values-and-operators}

- Liczby, na przykład `1.5`; teksty w cudzysłowach, na przykład `"Wschód"`; oraz wartości `TRUE` (1), `FALSE` (0), `NA`, `ERR`, `PI`, `RAND`, `NOW` i `TODAY`.
- Operatory, od najniższego do najwyższego priorytetu: `&` (łączy teksty); `#AND#` i `#OR#`; `#NOT#`; `<=` i `>=`; `<`, `>`, `=` i `<>`; `+` i `-`; `*` i `/`; znak minus przed wartością; `^` (potęga). Kolejność zmienisz nawiasami.
- Funkcje, na przykład `SUM(Styczeń .. Marzec)`. Zobacz [Funkcje](05-functions.md).
- `//` zaczyna komentarz, który trwa do końca formuły.

### Odwołania do innych arkuszy {#other-worksheets}

Napisz nazwę innego arkusza modelu, a po niej `::`, żeby użyć jego komórek: `Detal::Sprzedaż`. Wewnątrz funkcji umieść nazwę arkusza w argumencie: `SUM(Detal::Sprzedaż)`. Kategorie obu arkuszy są dopasowywane według nazw. Nazwa arkusza przed `::` może zawierać łącznik, na przykład `Sprzedaż-Wschód::Total`, gdy model ma arkusz o tej nazwie; w przeciwnym razie łącznik jest znakiem minus.

## Sprawdzanie formuł {#checking-formulas}

Każda linia formuły pokazuje swój stan ikoną: Checked, Error, Mismatch, Circular albo Unchecked. Ich znaczenie opisuje punkt [Formuła](02-concepts.md#formula). Gdy ustawienie Inline formula errors jest włączone, komunikat pod linią z problemem mówi, co jest nie tak; w przeciwnym razie kliknij ikonę linii, żeby zobaczyć komunikat na pasku stanu. Zobacz [Komunikaty o formułach](15-troubleshooting.md#formula-messages).

Gdy ustawienie Auto-check formulas jest wyłączone, zmienione formuły pozostają w stanie Unchecked i nie są obliczane. Żeby je sprawdzić, wybierz polecenie Worksheet > Check Formulas (Command-K) – sprawdza ono zaznaczone formuły, a gdy żadna nie jest zaznaczona, wszystkie. Kliknięcie ikony niesprawdzonej formuły sprawdza ją.

## Priorytet i nakładanie się {#priority-and-overlap}

Gdy dwie formuły obliczają tę samą komórkę, wygrywa formuła o wyższym numerze linii. Żeby zmienić priorytet formuły, przeciągnij jej linię w inne miejsce panelu formuł. Pusta ostatnia linia zawsze zostaje ostatnia.

Gdy Overlap info ma wartość On, linie mówią, na które formuły nachodzą: Overlaps formula 2, Overlapped by formulas 3, 4. Gdy ma wartość Audit, linie wymieniają też komórki, w których wpisane wartości zasłaniają wyniki formuły. Gdy zaznaczona formuła nachodzi na inne, kliknij Formula Overlap na pasku stanu albo kliknij linię z klawiszem Control i wybierz Formula Overlap…. Okno wyskakujące wymienia formuły, które mają z nią wspólne komórki. Przeciągnij uchwyt zaznaczonej formuły w dół, żeby podnieść jej priorytet, albo w górę, żeby go obniżyć.

## Oznaczanie komórek {#marking-cells}

Oznaczanie pokazuje, które komórki oblicza formuła. Przy zaznaczonej linii formuły wybierz polecenie Worksheet > Mark Cells (Shift-Command-M): komórki obliczane przez formułę zostają oznaczone w panelu danych kolorem oznaczania – ciemnym tam, gdzie formuła je oblicza, i jasnym tam, gdzie zasłania je inna formuła albo wpisana wartość. Gdy zaznaczone są komórki, a żadna formuła nie jest zaznaczona, wybierz polecenie Worksheet > Mark Formulas, żeby oznaczyć linie formuł, które obliczają te komórki.

Gdy na karcie Formulas inspektora jest włączone ustawienie Auto-mark calculated cells, zaznaczenie formuły oznacza jej komórki bez polecenia. Karta Formulas, z ustawieniami Auto-check formulas, Inline formula errors i Overlap info, pojawia się, gdy formuła jest zaznaczona albo wpisywana. Gdy na karcie View, widocznej, gdy żadna formuła nie jest zaznaczona, jest włączone ustawienie Auto-mark calculating formulas, zaznaczenie komórek oznacza ich formuły. Jak zmienić kolor oznaczania – zobacz [Ustawienia](12-settings.md#marking-color).

## Przeliczanie {#recalculation}

Myriorama przelicza formuły, gdy zmieniają się ich dane. Żeby przeliczać tylko na żądanie, otwórz kartę Recalc inspektora i ustaw Recalculate na Manually; gdy wyniki są nieaktualne, przycisk Calc na pasku stanu jest wyróżniony. Żeby przeliczyć, kliknij Calc albo wybierz polecenie Worksheet > Recalculate (Command-=).

### Odwołania cykliczne {#circular-references}

Gdy komórki zależą od siebie nawzajem, ich formuły pokazują stan Circular, a na pasku stanu pojawia się przycisk z okrągłymi strzałkami; kliknij go, żeby przejść do pierwszej takiej formuły. Myriorama powtarza obliczanie tych komórek tyle razy, ile ustawiono w polu Iterations na karcie Recalc (od 1 do 32 767).

<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Prezentacje {#presentations}

Prezentacja to zestaw stron, na których układasz rysunki, tekst, obrazy oraz aktualizowane na bieżąco tabele i wykresy swoich widoków. Prezentacje są wymienione na pasku bocznym w sekcji Presentations; kliknij prezentację, żeby pokazać ją w oknie. Strony są zawsze jasne, zarówno w jasnym, jak i w ciemnym wyglądzie.

![Strona prezentacji z blokiem tekstu z tytułem, hotview sum dla Europy, blokiem tekstu z notatką i strzałką wskazującą hotview oraz zgrupowanymi owalem i prostokątem](images/08-presentation.png)

## Tworzenie prezentacji {#creating-a-presentation}

Wybierz polecenie Create > Presentation albo kliknij z klawiszem Control pustą część paska bocznego i wybierz New Presentation. Nowa, pusta prezentacja pojawia się w oknie. Utworzenie hotview albo wykresu w modelu bez prezentacji także tworzy prezentację.

Żeby zmienić nazwę prezentacji, zaznacz ją na pasku bocznym i naciśnij Return, kliknij ją dwukrotnie albo kliknij ją z klawiszem Control i wybierz Rename. Żeby ją usunąć, zaznacz ją i naciśnij Delete albo kliknij ją z klawiszem Control i wybierz Delete.

## Rysowanie {#drawing}

Pasek narzędzi prezentacji ma narzędzia Select, Line, Oval, Rectangle i Text Block. Te same kształty są w menu Create > Draw.

1. Kliknij narzędzie.
2. Przeciągnij na stronie, żeby narysować obiekt. Kliknięcie bez przeciągania rysuje obiekt o domyślnym rozmiarze.

Po narysowaniu wraca narzędzie Select. Żeby narysować kilka obiektów jednym narzędziem, kliknij narzędzie z klawiszem Option. Przy wybranym narzędziu naciśnij Return, żeby umieścić obiekt o domyślnym rozmiarze blisko lewego górnego rogu strony. Naciśnij Esc, żeby wrócić do narzędzia Select.

### Bloki tekstu {#text-blocks}

Narysuj blok tekstu i pisz. Żeby później zmienić tekst, kliknij blok dwukrotnie albo zaznacz go i naciśnij Return lub F2. Kliknij poza blokiem, żeby skończyć; naciśnij Esc, żeby wrócić do tekstu sprzed edycji. Blok tekstu pozostawiony pusty zostaje usunięty. Bold, Italic i Underline na pasku narzędzi oraz Strikethrough w menu Format zmieniają zaznaczone bloki tekstu. Blok tekstu zachowuje narysowany rozmiar; nie rośnie razem z tekstem.

## Zaznaczanie i układanie obiektów {#arranging-objects}

- Kliknij obiekt, żeby go zaznaczyć; kliknij z klawiszem Shift, żeby dodać obiekt do zaznaczenia albo go z niego usunąć. Przeciągnij po pustej części strony, żeby zaznaczyć obiekty wewnątrz prostokąta. Naciśnij Command-A, żeby zaznaczyć wszystkie obiekty, a Tab lub Shift-Tab, żeby zaznaczyć następny lub poprzedni obiekt.
- Przeciągnij zaznaczone obiekty, żeby je przesunąć, albo naciskaj klawisze strzałek, żeby przesuwać je o 1 punkt; z klawiszem Shift – o 10 punktów. Żeby zmienić rozmiar obiektu, zaznacz tylko ten obiekt i przeciągnij jeden z jego uchwytów.
- Naciśnij Delete, żeby usunąć zaznaczone obiekty.
- Wybierz polecenie Presentation > Bring to Front albo Presentation > Send to Back lub kliknij te polecenia na pasku narzędzi, żeby zmienić, które obiekty leżą na wierzchu.
- Wybierz polecenie Presentation > Group, żeby połączyć zaznaczone obiekty w jeden; wybierz polecenie Presentation > Ungroup, żeby rozdzielić grupę.

Cut, Copy i Paste działają na obiektach. Obiekty wklejone tam, skąd pochodzą, przesuwają się w dół i w prawo. Żeby wkleić obraz albo tekst z innego programu, wybierz polecenie Edit > Paste; żeby wybrać między Picture a Text, wybierz polecenie Edit > Paste Special….

### Siatka {#grid}

Wybierz polecenie Presentation > Show Grid, żeby pokazać siatkę na stronach, i Presentation > Align to Grid, żeby obiekty przyciągały się do niej podczas rysowania, przeciągania i zmiany rozmiaru. Przesuwanie obiektów klawiszami strzałek pomija siatkę. Odstęp siatki ustawisz na karcie Page inspektora.

## Styl obiektu {#object-style}

Zaznacz obiekty i otwórz kartę Style inspektora:

- Position and Size – X, Y, Width i Height.
- Lines – Line style i Line color; dla linii Arrows: None, At End albo At Both Ends.
- Colors – Fill color, dla wszystkich obiektów oprócz linii.
- Shadow – None, Small albo Large.
- Text – dla bloków tekstu: Family, Size, wyróżnienie, Text color i Alignment Left, Center albo Right.

## Strony {#pages}

Otwórz kartę Page inspektora, żeby ustawić:

- Grid – Grid width i Grid height, od 1 do 72 punktów; Show grid oraz Align objects to grid.
- Pages – Horizontal pages i Vertical pages, każde od 1 do 10, oraz Show page breaks.

Rozmiar strony wynika z Page Setup. Zobacz [Ustawienia strony](09-printing.md#page-setup).

## Notatki {#notes}

Każda prezentacja ma notatkę. Kliknij Notes w inspektorze i pisz.

## Hotviewy {#hotviews}

Hotview pokazuje widok albo jego część w prezentacji i zmienia się, gdy zmieniają się dane.

1. W widoku zaznacz, co ma być pokazane: całą tabelę, blok komórek albo nazwy elementów. Gdy nic konkretnego nie jest zaznaczone, hotview pokazuje cały widok.
2. Wybierz polecenie Create > Hotview albo kliknij Hotview na pasku narzędzi.
3. Jeśli model ma już prezentacje, wybierz prezentację w polu Add to albo New presentation i kliknij Add.

Hotview pojawia się w prezentacji zaznaczony. Kliknij hotview dwukrotnie, żeby przejść do jego widoku z zaznaczonym jego obszarem. Gdy usuniesz widok albo jego arkusz, hotview staje się obrazem swojego ostatniego wyglądu; pasek stanu pokazuje komunikat Hotviews and charts of the deleted view became pictures.

## Wykresy {#charts}

Wykres rysuje dane widoku w prezentacji i nadąża za zmianami danych.

![Prezentacja z trzema wykresami: zaznaczonym wykresem słupkowym godzin podróży, wykresem kołowym bieżącego roku według podróży i wykresem HLCO cen; karta Chart inspektora pokazuje ustawienia wykresu słupkowego](images/08-charts.png)

1. W widoku zaznacz komórki albo nazwy elementów do wykresu. Każdy wiersz albo kolumna staje się serią.
2. Wybierz polecenie Create > Chart albo kliknij komórkę z klawiszem Control i wybierz Chart. Oba polecenia są niedostępne, gdy zaznaczenie nie dałoby żadnej serii albo dałoby więcej niż 23 serie.
3. Jeśli model ma już prezentacje, wybierz prezentację w polu Add to albo New presentation i kliknij Add.

Wykres pojawia się w prezentacji zaznaczony. Create > Chart jest niedostępne, gdy zaznaczenie nie dałoby żadnej serii albo dałoby więcej niż 23 serie. Gdy usuniesz widok albo jego arkusz, wykres staje się obrazem swojego ostatniego wyglądu.

### Ustawienia wykresu {#chart-settings}

Zaznacz jeden wykres i otwórz kartę Chart inspektora:

- Type – Bar, Stacked Bar, Horizontal Bar, Horizontal Stacked Bar, Line, Area, Mixed, Pie, Scatter albo HLCO. Scale to 100% jest dostępne dla typów skumulowanych. Wykres punktowy wymaga dwóch serii.
- Assign series – By row albo By column.
- Titles – Title, X-axis title i Y-axis title.
- Legend – Show legend i Legend position. Dla wykresów kołowych Pie labels pokazuje Percent albo Value.
- Y axis – Automatic albo własne Minimum, Maximum i Step oraz Number format wartości. Dla wykresów kołowych dostępne jest tylko Number format; określa ono, jak są pokazywane etykiety Value.
- Series (Slices dla wykresów kołowych) – wybierz serię albo wycinek, a potem ustaw jej Label, Color i Visible; dla wykresów mieszanych Mixed type Bar, Line albo Area; dla wykresów Bar, Stacked Bar, Line, Area i Mixed – Plot against 2nd Y-axis; dla wykresów kołowych – Exploded.

Żeby zmienić tytuł wykresu, kliknij go dwukrotnie na stronie albo zaznacz wykres i naciśnij Return; Return dodaje też tytuł do wykresu, który go nie ma. Kliknij dwukrotnie etykietę w legendzie, żeby ją zmienić. Kliknij dwukrotnie w innym miejscu wykresu, żeby przejść do jego widoku.

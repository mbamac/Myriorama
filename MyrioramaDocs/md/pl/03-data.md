<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Praca z danymi {#working-with-data}

Ten rozdział opisuje, jak wprowadzać dane, nazywać i porządkować elementy i kategorie oraz zmieniać wiele komórek naraz.

## Zaznaczanie {#selecting}

- Kliknij komórkę, żeby ją zaznaczyć. Kliknij inną komórkę z klawiszem Shift albo przeciągnij, żeby zaznaczyć blok komórek.
- Kliknij nazwę elementu, żeby zaznaczyć element: jego nazwę i wszystkie jego komórki. Kliknij z klawiszem Shift inną nazwę tej samej kategorii, żeby zaznaczyć ciąg elementów.
- Gdy zaznaczone są nazwy elementów, kliknij z klawiszem Shift nazwy innej kategorii, żeby zawęzić zaznaczenie do komórek, w których obie się spotykają.
- Gdy zaznaczone są nazwy elementów, kliknij nazwę z klawiszem Command, żeby zostawić zaznaczone tylko nazwy, albo kliknij z klawiszem Command komórkę, żeby zostawić tylko komórki. To samo robią polecenia Edit > Select Item Names i Edit > Select Cells Only.
- Kliknij kafelek kategorii, żeby zaznaczyć kategorię.
- Kliknij pole na przecięciu nazw wierszy i kolumn, żeby zaznaczyć wszystkie komórki pokazanej strony. To samo robi Command-A; gdy zaznaczone są nazwy elementów, zaznacza wszystkie elementy ich kategorii.

Klawisze strzałek przesuwają zaznaczenie; Shift ze strzałką je rozszerza, a Command ze strzałką przechodzi do krawędzi tabeli. Tab przechodzi o jedną komórkę w prawo, a Shift-Tab o jedną komórkę w lewo. Home i End przechodzą do pierwszej i ostatniej komórki strony.

## Wprowadzanie danych do komórek {#entering-data}

Zaznacz komórkę i zacznij pisać; to, co wpisujesz, zastępuje zawartość komórki. Gdy najpierw wpiszesz `=` albo `+`, zaczynasz formułę; zobacz [Formuły](04-formulas.md). Żeby zmienić zawartość komórki, kliknij ją dwukrotnie, naciśnij F2 albo wybierz polecenie Edit > Edit Selection. Naciśnij Return, żeby zakończyć i zostać w komórce, albo Tab, żeby zakończyć i przejść do następnej komórki; naciśnij Esc, żeby anulować. Gdy wpisujesz na komórce od nowa, klawisze strzałek też kończą wpis i przechodzą dalej.

Myriorama rozpoznaje to, co wpisujesz:

- Liczbę, z symbolem waluty lub bez niego, z separatorami tysięcy, znakiem procentu, nawiasami dla liczby ujemnej albo wykładnikiem, np. `1.200 PLN`, `15%`, `(40)` albo `1,5E3`.
- Datę lub godzinę zapisaną tak, jak zapisuje je twój region, np. `14.03.2026` albo `9:30`.
- Wszystko inne to tekst. Żeby wpisać tekst, który wygląda jak liczba, zacznij go od cudzysłowu (`"`); cudzysłów nie zostaje zachowany.
- `@NA` wpisuje wartość NA, a `@ERR` – wartość Error.

Gdy w ustawieniach włączone jest Auto-format cells, komórka z formatem liczbowym General przyjmuje format tego, co wpiszesz: po wpisaniu `1.200 PLN` komórka pokazuje kwotę w walucie. Zobacz [Ustawienia](12-settings.md#auto-format-cells).

Wartość wpisana w komórce, którą oblicza formuła, zastępuje wartość obliczoną; pasek stanu pokazuje komunikat This value overrides a calculated value z przyciskiem Undo.

Żeby usunąć wpisane wartości, zaznacz komórki i naciśnij Delete. Wartości obliczane przez formuły zostają. Delete opróżnia zaznaczone komórki na stronach objętych zaznaczeniem; gdy komórki zaznaczono przez nazwy elementów, opróżnia je na wszystkich stronach.

## Dodawanie elementów {#adding-items}

Najpierw zaznacz nazwę elementu, a potem:

- Żeby dodać element za nim, naciśnij Return, kliknij Add Item na pasku narzędzi albo wybierz polecenie Edit > Add Item.
- Żeby dodać element przed nim, naciśnij Shift-Return albo wybierz polecenie Edit > Add Item Before.

Nowy element kontynuuje serię nazwy obok, np. `Q2` po `Q1` albo `February` po `January`, albo dostaje nazwę domyślną, np. `Item A2`. Jego nazwa jest zaznaczona, żeby można było wpisać nową; naciśnij Return, żeby ją zachować. Element dodany obok członka grupy dołącza do tej grupy. Gdy w ustawieniach włączone jest Replicate styles when adding items, nowy element przejmuje style i rozmiar elementu, obok którego go dodano.

Żeby dodać kilka elementów naraz, zaznacz nazwę elementu i wybierz polecenie Create > Items…. Wpisz liczbę elementów (od 1 do 10 000) i opcjonalnie nazwę pierwszego elementu, a żeby dodać je przed zaznaczonym elementem, zaznacz Create items before selection. Kliknij Create.

Możesz też przeciągać w siatce arkusza, czyli w obszarze poza tabelą. Zacznij przeciąganie w pierwszym wierszu pod tabelą, żeby dodać wiersze, albo w pierwszej kolumnie na prawo od niej, żeby dodać kolumny; elementy są dodawane za ostatnim elementem najbardziej wewnętrznej kategorii, a ich nazwy pojawiają się w trakcie przeciągania. Przeciągnij z powrotem, żeby usunąć puste elementy z końca; elementy z danymi, także z wartościami obliczonymi, zostają, o czym informuje pasek stanu. Ustawienia Show worksheet grid w ustawieniach programu i Worksheet grid w ustawieniach widoku pokazują tylko linie siatki; przeciąganie działa w obu przypadkach.

## Zmiana nazw elementów i kategorii {#renaming}

Kliknij dwukrotnie nazwę elementu albo kafelek kategorii albo zaznacz go i naciśnij F2, a potem wpisz nową nazwę i naciśnij Return. Formuły, które używają starej nazwy, w tym arkuszu i w innych, zostają zmienione na nową. Gdy nazwa jest pusta, zawiera podział wiersza albo jest już używana, pasek stanu podaje przyczynę, a nazwa zostaje otwarta do edycji.

## Usuwanie elementów {#deleting-items}

Zaznacz nazwy elementów i naciśnij Delete albo wybierz polecenie Edit > Delete Item (Delete Items, gdy zaznaczonych jest kilka elementów). Elementy znikają razem ze swoimi komórkami. Gdy któraś z komórek zawierała dane, pasek stanu podaje, ile ich było, z przyciskiem Undo. Kategoria zawsze zachowuje co najmniej jeden element.

## Dodawanie kategorii {#adding-categories}

Wybierz polecenie Create > Category albo Edit > Add Category, kliknij Add Category na pasku narzędzi albo zaznacz kafelek kategorii i naciśnij Return. Nowa kategoria trafia obok zaznaczonego kafelka, po jego zewnętrznej stronie; gdy żaden kafelek nie jest zaznaczony, trafia na koniec wierszy. Dostaje jeden element, a jej nazwa jest zaznaczona, żeby można było wpisać nową. Arkusz może mieć do 12 kategorii.

Żeby usunąć kategorię, usuń wszystkie jej elementy oprócz jednego, zaznacz jej kafelek i naciśnij Delete albo wybierz polecenie Edit > Delete Category. Arkusz zawsze zachowuje co najmniej jedną kategorię.

## Przenoszenie elementów {#moving-items}

Żeby zmienić kolejność elementów, zaznacz ich nazwy i przeciągnij je z klawiszem Option na inną nazwę tej samej kategorii. Elementy trafiają przed tę nazwę albo za nią, zależnie od tego, na którą połowę nazwy je upuścisz, i dołączają do jej grupy. Zachowują swoje komórki i formuły. Podsumowania grupy nie można przenieść. Żeby uporządkować elementy według nazw albo wartości ich komórek, zobacz [Sortowanie elementów](#sorting-items).

## Grupy {#groups}

Grupa nadaje nazwę sąsiednim elementom jednej kategorii.

1. Zaznacz nazwy elementów do zgrupowania. Muszą stać obok siebie w jednej grupie albo na początku kategorii.
2. Wybierz polecenie Create > Item Group albo kliknij Group na pasku narzędzi.
3. Wpisz nazwę grupy i naciśnij Return.

Gdy w ustawieniach ustawione jest Automatic group summary, nowa grupa od razu dostaje to podsumowanie. Grupy mogą zawierać inne grupy, do ośmiu poziomów zagnieżdżenia.

Żeby usunąć grupę, ale zachować jej elementy, zaznacz nazwę grupy i wybierz polecenie Worksheet > Ungroup Items. Jej podsumowanie staje się zwykłym elementem. Żeby usunąć grupę razem z elementami, zaznacz nazwę grupy i naciśnij Delete.

### Podsumowania grup {#group-summaries}

Podsumowanie to element na końcu grupy. Żeby je dodać, zaznacz nazwę grupy i wybierz polecenie Worksheet > Add Group Summary… albo kliknij Group Summary na pasku narzędzi. Wybierz Total, Average, Minimum, Maximum, Count, Standard Deviation albo Custom i kliknij Add. Każdy wybór oprócz Custom dodaje formułę, która oblicza podsumowanie z członków grupy, np. `GROUPSUM`; podsumowanie Custom to pusty element na twoją własną formułę. Grupa ma co najwyżej jedno podsumowanie.

### Zwijanie grup {#collapsing-groups}

Grupę z podsumowaniem można zwinąć, żeby pokazywała tylko swoją nazwę i podsumowanie. Zaznacz nazwę grupy i wybierz polecenie Worksheet > Collapse Group; wybierz polecenie Worksheet > Expand Group, żeby znów pokazać członków grupy. Zwiniętą grupę możesz też rozwinąć, klikając dwukrotnie jej znacznik. Zwinięcie dotyczy tylko bieżącego widoku.

## Ukrywanie i pokazywanie elementów {#hiding-items}

Żeby ukryć elementy w bieżącym widoku, zaznacz ich nazwy i wybierz polecenie Worksheet > Hide Items albo kliknij Hide Items na pasku narzędzi. Gdy zaznaczysz komórki i wybierzesz Hide Items, ukryte zostaną ich wiersze. Ukryte elementy nie są usuwane, a formuły nadal je obliczają.

Żeby ukryć elementy tylko tam, gdzie występują razem z określonymi elementami innej kategorii w tym samym obszarze, zaznacz nazwy, kliknij z klawiszem Shift nazwy tej drugiej kategorii i wybierz Hide Items.

Gdy w ustawieniach widoku włączone jest Item markers, znacznik na krawędzi nazw pokazuje, gdzie są ukryte elementy. Żeby znów pokazać elementy:

- Kliknij dwukrotnie znacznik.
- Zaznacz nazwy lub komórki obok znacznika i wybierz polecenie Worksheet > Show Items.
- Wybierz polecenie Worksheet > Show All albo kliknij Show All na pasku narzędzi, żeby pokazać wszystkie ukryte elementy widoku.

Widok musi pokazywać co najmniej jeden element każdej kategorii. Gdy ukrycie nie zostawiłoby żadnego, Myriorama nie ukrywa elementów, a pasek stanu podaje przyczynę.

Elementy możesz też ukryć, przeciągając krawędź nazwy elementu najbardziej wewnętrznej kategorii, aż wiersz lub kolumna będzie węższa niż 3 punkty; pasek stanu pokazuje wtedy Hide.

## Sortowanie elementów {#sorting-items}

Sortowanie zmienia kolejność elementów we wszystkich widokach.

1. Zaznacz nazwy elementów do posortowania.
2. Wybierz polecenie Worksheet > Sort Items….
3. W polu Sort by wybierz Item names albo Cell contents.
4. Przy sortowaniu według zawartości komórek wybierz do trzech kluczy. Klucz to połączenie elementów innych kategorii, np. `Zachód:Sprzedaż`; o kolejności decydują jego komórki. Kolejne klucze rozstrzygają między elementami, które wcześniejsze klucze zostawiają równe. Żeby wskazać klucz w tabeli, kliknij Choose in Grid i kliknij komórkę albo nazwę innej kategorii; naciśnij Esc, żeby wrócić bez wskazywania.
5. Wybierz Ascending albo Descending – przy sortowaniu według zawartości komórek dla każdego klucza. Ignore case, domyślnie włączone, traktuje wielkie i małe litery jako równe.
6. Kliknij Sort.

Sortowane są tylko zaznaczone elementy, w obrębie swojej grupy i na zajmowanych przez nie miejscach. Podsumowania grup zostają na końcu, a puste wartości trafiają na koniec w obu kierunkach. Nazwy, które da się odczytać jako liczby, są sortowane jak liczby. Liczby trafiają przed teksty albo za nie zgodnie z ustawieniem Sort numbers w ustawieniach; Error i NA trafiają za teksty.

## Data Fill {#data-fill}

Data Fill wypełnia zaznaczone komórki albo zaznaczone nazwy elementów ciągiem liczb, dat lub godzin.

1. Zaznacz komórki do wypełnienia. Żeby wypełnić nazwy elementów, zaznacz nazwy i wybierz polecenie Edit > Select Item Names.
2. Wybierz polecenie Worksheet > Data Fill….
3. Wpisz Start, Step i opcjonalnie End.
4. W polu Step type wybierz Linear (dodawanie kroku), Geometric (mnożenie przez krok) albo – dla dat – By days, By weeks, By months lub By years.
5. W polu Fill wybierz By row albo By column. Ten wybór nie jest dostępny dla nazw elementów.
6. Kliknij Fill.

Puste Start lub Step oznacza 1 (puste Step oznacza 2 dla Geometric); dla dat puste Start oznacza dzisiejszy dzień. Wypełnianie kończy się na End albo na ostatniej zaznaczonej komórce. Gdy End leży po przeciwnej stronie Start, wypełniane jest tylko Start. Żeby wypełnić godzinami, wpisz krok jako czas, np. `0:30`. Nazw elementów nie można wypełnić godzinami; nazwa, która jest już używana, zatrzymuje wypełnianie. Gdy wypełnione wartości przykrywają wartości obliczone, pasek stanu o tym informuje, z przyciskiem Undo.

## Wycinanie, kopiowanie i wklejanie {#copy-and-paste}

Polecenia Edit > Cut, Edit > Copy i Edit > Paste działają na komórkach, elementach i liniach formuł.

- Copy bierze zaznaczone komórki albo zaznaczone elementy z ich komórkami, albo zaznaczone nazwy elementów. Komórki obliczane są kopiowane jako ich wartości, razem ze stylami. Inne programy dostają komórki jako tekst rozdzielony tabulatorami.
- Cut kopiuje, a potem usuwa zaznaczenie w jednym kroku: komórki tracą wpisane wartości, a elementy znikają razem ze swoimi komórkami. Samych nazw nie można wyciąć.
- Paste wstawia komórki od lewego górnego rogu zaznaczenia, a elementy – za zaznaczonym elementem. Po poleceniu Edit > Select Item Names wklejanie zastępuje zaznaczone nazwy. Tekst z innego programu jest odczytywany tak, jakby został wpisany; gdy zaznaczona jest nazwa elementu, jego wiersze stają się nowymi elementami.

Pasek stanu informuje, gdy wklejono tylko komórki mieszczące się w arkuszu, gdy wklejone wartości przykrywają wartości obliczone i gdy część komórek pominięto, bo kategorie mają różne liczby elementów.

### Paste Special {#paste-special}

Wybierz polecenie Edit > Paste Special…, żeby wybrać, co wkleić:

- Values, Styles albo oba.
- Dla wartości: Replace existing values, Add to existing values, Subtract from existing values albo Paste into empty cells only. Dodawanie i odejmowanie liczy wartości niebędące liczbami jako 0.
- Transpose rows and columns, żeby wiersze kopiowanego bloku stały się kolumnami.

Paste Special nie jest dostępne, gdy zaznaczone są tylko nazwy, kafelek kategorii albo formuły.

## Czyszczenie komórek {#clearing-cells}

Wybierz polecenie Edit > Clear…, żeby wybrać, co usunąć z zaznaczonych komórek:

- Data only – usuwa wpisane wartości; wartości obliczane przez formuły wracają.
- Data & calculated values – przykrywa pustymi komórkami także wartości obliczone; formuły zostają.
- Styles only – usuwa style i zachowuje dane.

Kliknij Clear. Clear… działa na tych samych stronach co Delete.

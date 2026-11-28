<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Funkcje {#functions}

Funkcje obliczają wartości, których nie da się zapisać samymi operatorami, np. sumę, datę albo ratę pożyczki. Ten rozdział wymienia wszystkie funkcje pogrupowane według kategorii, w tej samej kolejności co Help > Functions Reference.

## Używanie funkcji {#using-functions}

Funkcję zapisujesz w formule jej nazwą, a po niej argumentami w nawiasach, oddzielonymi przecinkami albo średnikami, np. `Razem = SUM(Styczeń .. Marzec)`. Nazwy funkcji można pisać wielkimi albo małymi literami. Nazwa może też zaczynać się od `@`, np. `@SUM(Sprzedaż)`.

Żeby wstawić funkcję podczas pisania formuły, kliknij Functions… na pasku formuły, wybierz funkcję i kliknij Insert. Funkcja trafia do formuły z symbolami zastępczymi argumentów, które musisz podać. Żeby poczytać o funkcjach bez pisania formuły, wybierz Help > Functions Reference.

## Jak czytać sygnaturę {#reading-a-signature}

Opis każdej funkcji niżej zaczyna się od jej sygnatury, np. `ROUNDUP(x, n, [type])`:

- Słowa w nawiasach to symbole zastępcze argumentów.
- Argument w nawiasach kwadratowych jest opcjonalny. Argumenty opcjonalne można pomijać tylko od końca.
- `list` oznacza jedną lub więcej wartości albo odwołań. Odwołanie na liście oznacza wszystkie komórki, które wskazuje; puste komórki zakresu są pomijane. W `CHOOSE` lista to wartości do wyboru, po jednej na argument.
- `range`, `group` oraz argumenty `values` i `search` funkcji `LOOKUP` i funkcji SELECT oznaczają jedno odwołanie do grupy, kategorii albo zakresu elementów, które oznacza wszystkie ich komórki.
- Argument, po którym stoi `, …`, można powtarzać: podaj tyle, ile potrzebujesz, np. kluczy funkcji SELECT.
- Funkcję bez nawiasów, np. `PI` albo `TODAY`, zapisuje się samą nazwą.

## Error i NA {#error-and-na}

W większości funkcji, gdy argument ma wartość `Error`, wynikiem jest `Error`; gdy argument ma wartość `NA`, wynikiem jest `NA`; a gdy są obie, wynikiem jest `Error`. Te funkcje mają własne reguły:

- `IF` i `CHOOSE` patrzą tylko na warunek albo pozycję i na wartość, którą wybierają.
- `ISERR`, `ISNA`, `ISEMPTY`, `ISNUMBER` i `ISSTRING` sprawdzają wartości i same nigdy nie dają `Error` ani `NA`.
- `COUNT`, `PURECOUNT`, `GROUPCOUNT` i `SELECTCOUNT` liczą komórki zawierające `Error` albo `NA`.
- `LOOKUP` i funkcje SELECT patrzą tylko na klucze i na wartości, które wybierają.
- `N` i `S` patrzą tylko na pierwszą komórkę swojego zakresu.

Tam, gdzie funkcja oczekuje liczby, tekst liczy się jako 0. Funkcja daje `Error`, gdy jej wynik nie jest liczbą skończoną.

## Funkcje Calendar {#calendar-functions}

### D360 {#fn-d360}

`D360(start, end)`

Daje liczbę dni między dwiema datami w roku złożonym z dwunastu miesięcy po 30 dni.

### DATE {#fn-date}

`DATE(year, month, day)`

Daje liczbę daty danego dnia.

Rok to 1900–2099 albo 0–199 liczone od 1900.

### DATEDIF {#fn-datedif}

`DATEDIF(start, end, format)`

Daje czas między dwiema datami.

Format "y" daje pełne lata, "m" – pełne miesiące, "d" – dni, "md" – dni bez miesięcy i lat, "ym" – miesiące bez lat, "yd" – dni bez lat. Data start nie może być późniejsza niż end.

### DATEINFO {#fn-dateinfo}

`DATEINFO(date, attribute)`

Daje informację o dacie.

Przy attribute 1 daje krótką nazwę dnia, 2 – nazwę dnia, 3 – dzień tygodnia (0 = poniedziałek), 4 – tydzień roku, 5 – krótką nazwę miesiąca, 6 – nazwę miesiąca, 7 – liczbę dni w miesiącu, 8 – liczbę dni do końca miesiąca, 9 – liczbę daty ostatniego dnia miesiąca, 10 – kwartał, 11 – czy rok jest przestępny, 12 – dzień roku, 13 – liczbę dni do końca roku.

### DATEVALUE {#fn-datevalue}

`DATEVALUE(string)`

Daje liczbę daty dla daty zapisanej jako tekst, np. "23-May-87".

### DAY {#fn-day}

`DAY(date)`

Daje dzień miesiąca z daty, od 1 do 31.

### HOUR {#fn-hour}

`HOUR(time)`

Daje godzinę z czasu, od 0 do 23.

### MINUTE {#fn-minute}

`MINUTE(time)`

Daje minutę z czasu, od 0 do 59.

### MONTH {#fn-month}

`MONTH(date)`

Daje miesiąc z daty, od 1 do 12.

### NOW {#fn-now}

`NOW`

Daje bieżącą datę i godzinę jako liczbę daty, w której czas jest częścią ułamkową.

### SECOND {#fn-second}

`SECOND(time)`

Daje sekundę z czasu, od 0 do 59.

### TIME {#fn-time}

`TIME(hour, minute, second)`

Daje liczbę czasu dla godziny, minuty i sekundy: ułamek doby.

### TIMEVALUE {#fn-timevalue}

`TIMEVALUE(string)`

Daje liczbę czasu dla czasu zapisanego jako tekst, np. "08:19:27 AM".

### TODAY {#fn-today}

`TODAY`

Daje liczbę daty dzisiejszego dnia.

### WEEKDAY {#fn-weekday}

`WEEKDAY(date)`

Daje dzień tygodnia z daty: od 0 dla poniedziałku do 6 dla niedzieli.

### WORKDAY {#fn-workday}

`WORKDAY(start, days, [holidays], [weekends])`

Daje datę przypadającą podaną liczbę dni roboczych po start albo przed nią, gdy days jest ujemne.

Argument holidays to daty do pominięcia; weekends to tekst z dniami wolnymi, od 0 dla poniedziałku do 6 dla niedzieli – "56", gdy argument jest pominięty, i "7", gdy dni wolnych nie ma.

### YEAR {#fn-year}

`YEAR(date)`

Daje rok z daty liczony od 1900: od 0 do 199.

## Funkcje Financial {#financial-functions}

### ACCRUED {#fn-accrued}

`ACCRUED(settlement, maturity, coupon, [par], [frequency], [basis])`

Daje odsetki naliczone od obligacji od jej ostatniego kuponu.

Pominięty par wynosi 100; frequency to liczba kuponów w roku (1, 2, 4 albo 12, zwykle 2); basis to sposób liczenia dni: 0 = 30/360 (zwykły), 1 = rzeczywista/rzeczywista, 2 = rzeczywista/360, 3 = rzeczywista/365.

### CTERM {#fn-cterm}

`CTERM(int, fv, pv)`

Daje liczbę okresów, w których inwestycja pv rośnie do fv przy stopie procentowej int.

### DB {#fn-db}

`DB(cost, salvage, life, period)`

Daje amortyzację środka trwałego w jednym okresie metodą degresywną.

### DDB {#fn-ddb}

`DDB(cost, salvage, life, period)`

Daje amortyzację środka trwałego w jednym okresie metodą podwójnie degresywną, nigdy poniżej jego wartości końcowej.

### FV {#fn-fv}

`FV(pmt, int, n)`

Daje wartość przyszłą równych płatności dokonywanych na końcu każdego z n okresów przy stopie procentowej int.

### FVAL {#fn-fval}

`FVAL(pmt, int, n, [type], [pv])`

Daje wartość przyszłą równych płatności i bieżącej kwoty pv.

Przy type 0 (zwykłym) płatność przypada na koniec każdego okresu, przy type 1 – na początek.

### IPAYMT {#fn-ipaymt}

`IPAYMT(prin, int, n, start, [end], [type], [fv])`

Daje część odsetkową rat pożyczki w okresach od start do end.

Raty są takie, jakie daje PAYMT z tymi samymi type i fv. Gdy end jest pominięty, liczy się tylko okres start.

### IRATE {#fn-irate}

`IRATE(n, pmt, pv, [type], [fv], [guess])`

Daje stopę procentową na okres, przy której n płatności spłaca pv.

Argument guess to punkt, od którego zaczyna się szukanie; pominięty wynosi 0,1.

### IRR {#fn-irr}

`IRR(guess, range)`

Daje wewnętrzną stopę zwrotu przepływów pieniężnych z zakresu; pierwszy z nich przypada teraz.

Argument guess to punkt, od którego zaczyna się szukanie.

### MIRR {#fn-mirr}

`MIRR(range, finance, reinvest)`

Daje zmodyfikowaną wewnętrzną stopę zwrotu przepływów pieniężnych z zakresu.

Przepływy ujemne są dyskontowane stopą finance, dodatnie rosną według stopy reinvest.

### NPER {#fn-nper}

`NPER(pmt, int, fv, [type], [pv])`

Daje liczbę okresów, w których płatności osiągają wartość przyszłą fv, zaczynając od pv.

Przy type 0 (zwykłym) płatność przypada na koniec każdego okresu, przy type 1 – na początek.

### NPV {#fn-npv}

`NPV(int, range)`

Daje wartość bieżącą przepływów pieniężnych z zakresu przy stopie procentowej int; pierwszy z nich przypada na koniec pierwszego okresu.

### PAYMT {#fn-paymt}

`PAYMT(prin, int, n, [type], [fv])`

Daje ratę na okres pożyczki prin spłacanej przez n okresów.

Przy type 0 (zwykłym) płatność przypada na koniec każdego okresu, przy type 1 – na początek; fv to kwota pozostała na końcu.

### PMT {#fn-pmt}

`PMT(prin, int, n)`

Daje ratę na okres pożyczki prin spłacanej przez n okresów przy stopie procentowej int.

### PPAYMT {#fn-ppaymt}

`PPAYMT(prin, int, n, start, [end], [type], [fv])`

Daje część kapitałową rat pożyczki w okresach od start do end.

Raty są takie, jakie daje PAYMT z tymi samymi type i fv. Gdy end jest pominięty, liczy się tylko okres start.

### PRICE {#fn-price}

`PRICE(settlement, maturity, coupon, yield, [redemption], [frequency], [basis])`

Daje cenę obligacji na 100 jej wartości nominalnej przy danej rentowności.

Pominięty redemption wynosi 100; frequency i basis – jak w ACCRUED.

### PV {#fn-pv}

`PV(pmt, int, n)`

Daje wartość bieżącą równych płatności dokonywanych na końcu każdego z n okresów przy stopie procentowej int.

### PVAL {#fn-pval}

`PVAL(pmt, int, n, [type], [fv])`

Daje wartość bieżącą równych płatności i przyszłej kwoty fv.

Przy type 0 (zwykłym) płatność przypada na koniec każdego okresu, przy type 1 – na początek.

### RATE {#fn-rate}

`RATE(fv, pv, n)`

Daje stopę procentową na okres, przy której pv rośnie do fv w n okresach.

### SLN {#fn-sln}

`SLN(cost, salvage, life)`

Daje amortyzację środka trwałego na okres metodą liniową.

### SYD {#fn-syd}

`SYD(cost, salvage, life, period)`

Daje amortyzację środka trwałego w jednym okresie metodą sumy cyfr lat.

### TERM {#fn-term}

`TERM(pmt, int, fv)`

Daje liczbę równych płatności dokonywanych na końcu każdego okresu, które osiągają wartość przyszłą fv.

### VDB {#fn-vdb}

`VDB(cost, salvage, life, start, end, [factor], [switch])`

Daje amortyzację degresywną środka trwałego od okresu start do end.

Pominięty factor wynosi 2 (200%); przy switch 0 (zwykłym) funkcja przechodzi na amortyzację liniową, gdy ta daje więcej, przy 1 – nigdy.

### YIELD {#fn-yield}

`YIELD(settlement, maturity, coupon, price, [redemption], [frequency], [basis])`

Daje rentowność obligacji kupionej po danej cenie na 100 jej wartości nominalnej.

Pominięty redemption wynosi 100; frequency i basis – jak w ACCRUED.

## Funkcje Group {#group-functions}

### GROUPAVG {#fn-groupavg}

`GROUPAVG(group)`

Daje średnią komórek grupy albo zakresu, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPCOUNT {#fn-groupcount}

`GROUPCOUNT(group)`

Daje liczbę niepustych komórek grupy albo zakresu, pomijając podsumowania grup, które obejmuje.

### GROUPMAX {#fn-groupmax}

`GROUPMAX(group)`

Daje największą wartość grupy albo zakresu, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPMIN {#fn-groupmin}

`GROUPMIN(group)`

Daje najmniejszą wartość grupy albo zakresu, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPSTD {#fn-groupstd}

`GROUPSTD(group)`

Daje odchylenie standardowe populacji w grupie albo zakresie, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPSTDS {#fn-groupstds}

`GROUPSTDS(group)`

Daje odchylenie standardowe próby w grupie albo zakresie, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPSUM {#fn-groupsum}

`GROUPSUM(group)`

Sumuje komórki grupy albo zakresu, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPVAR {#fn-groupvar}

`GROUPVAR(group)`

Daje wariancję populacji w grupie albo zakresie, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### GROUPVARS {#fn-groupvars}

`GROUPVARS(group)`

Daje wariancję próby w grupie albo zakresie, pomijając podsumowania grup, które obejmuje.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

## Funkcje Logical {#logical-functions}

### FALSE {#fn-false}

`FALSE`

Daje 0, wartość logiczną fałsz.

### IF {#fn-if}

`IF(condition, x, y)`

Daje x, gdy warunek jest prawdziwy, i y, gdy jest fałszywy.

Obliczana jest tylko zwracana wartość.

### ISEMPTY {#fn-isempty}

`ISEMPTY(cell)`

Daje 1, gdy komórka jest pusta, a 0 w przeciwnym razie.

Komórka ze spacjami albo z pustym tekstem nie jest pusta.

### ISERR {#fn-iserr}

`ISERR(x)`

Daje 1, gdy x ma wartość Error, a 0 w przeciwnym razie.

### ISNA {#fn-isna}

`ISNA(x)`

Daje 1, gdy x ma wartość NA, a 0 w przeciwnym razie.

### ISNUMBER {#fn-isnumber}

`ISNUMBER(x)`

Daje 1, gdy x nie jest tekstem: jest liczbą, NA, Error albo pustą komórką.

### ISSTRING {#fn-isstring}

`ISSTRING(x)`

Daje 1, gdy x jest tekstem, a 0 w przeciwnym razie.

### TRUE {#fn-true}

`TRUE`

Daje 1, wartość logiczną prawda.

## Funkcje Mathematical {#mathematical-functions}

### ABS {#fn-abs}

`ABS(x)`

Daje wartość bezwzględną x: liczbę bez znaku.

### ACOS {#fn-acos}

`ACOS(x)`

Daje kąt w radianach, którego cosinus wynosi x.

x musi leżeć między −1 a 1; kąt leży między 0 a π.

### ACOSH {#fn-acosh}

`ACOSH(x)`

Daje odwrotny cosinus hiperboliczny x, dla x równego co najmniej 1.

### ACOTH {#fn-acoth}

`ACOTH(x)`

Daje odwrotny cotangens hiperboliczny x, dla x mniejszego od −1 albo większego od 1.

### ACSCH {#fn-acsch}

`ACSCH(x)`

Daje odwrotny cosecans hiperboliczny x, dla x różnego od 0.

### ASECH {#fn-asech}

`ASECH(x)`

Daje odwrotny secans hiperboliczny x, dla x większego od 0 i nie większego od 1.

### ASIN {#fn-asin}

`ASIN(x)`

Daje kąt w radianach, którego sinus wynosi x.

x musi leżeć między −1 a 1; kąt leży między −π/2 a π/2.

### ASINH {#fn-asinh}

`ASINH(x)`

Daje odwrotny sinus hiperboliczny x.

### ATAN {#fn-atan}

`ATAN(x)`

Daje kąt w radianach, którego tangens wynosi x, między −π/2 a π/2.

### ATAN2 {#fn-atan2}

`ATAN2(x, y)`

Daje kąt w radianach punktu (x, y) mierzony od osi x.

Kąt leży między −π a π; x i y nie mogą być jednocześnie równe 0.

### ATANH {#fn-atanh}

`ATANH(x)`

Daje odwrotny tangens hiperboliczny x, dla x między −1 a 1.

### BETA {#fn-beta}

`BETA(z, w)`

Daje funkcję beta dla z i w.

### COS {#fn-cos}

`COS(x)`

Daje cosinus kąta x w radianach.

x leży między −1,35E10 a 1,35E10.

### COSH {#fn-cosh}

`COSH(x)`

Daje cosinus hiperboliczny x.

### COTH {#fn-coth}

`COTH(x)`

Daje cotangens hiperboliczny x, dla x różnego od 0.

### CSCH {#fn-csch}

`CSCH(x)`

Daje cosecans hiperboliczny x, dla x różnego od 0.

### DECIMAL {#fn-decimal}

`DECIMAL(hex)`

Daje liczbę zapisaną w tekście cyframi szesnastkowymi.

Najwyżej 8 cyfr; wartości od "80000000" w górę są ujemne.

### ERF {#fn-erf}

`ERF(lower, [upper])`

Daje funkcję błędu od 0 do lower albo od lower do upper.

### EXP {#fn-exp}

`EXP(x)`

Daje e do potęgi x.

x może wynosić najwyżej 709.

### FACT {#fn-fact}

`FACT(n)`

Daje silnię n: 1 × 2 × … × n.

n może wynosić najwyżej 170.

### GAMMA {#fn-gamma}

`GAMMA(x)`

Daje funkcję gamma dla x.

### HEX {#fn-hex}

`HEX(x)`

Daje liczbę całkowitą x zapisaną cyframi szesnastkowymi.

Liczby ujemne dają 8 cyfr. x leży między −2147483648 a 2147483647.

### INT {#fn-int}

`INT(x)`

Daje część całkowitą x, odrzucając część ułamkową.

### LN {#fn-ln}

`LN(x)`

Daje logarytm naturalny x, dla x większego od 0.

### LOG {#fn-log}

`LOG(x)`

Daje logarytm dziesiętny x, dla x większego od 0.

### MOD {#fn-mod}

`MOD(x, y)`

Daje resztę z dzielenia x przez y, ze znakiem x.

### PI {#fn-pi}

`PI`

Daje π, 3,14159…

### RAND {#fn-rand}

`RAND`

Daje liczbę losową od 0 do 1, nową przy każdym przeliczeniu modelu.

### ROUND {#fn-round}

`ROUND(x, n)`

Zaokrągla x do n cyfr po przecinku albo przed nim, gdy n jest ujemne.

Połówki są zaokrąglane od zera. n leży między −100 a 100.

### ROUNDDOWN {#fn-rounddown}

`ROUNDDOWN(x, n, [type])`

Zaokrągla x w dół do n cyfr po przecinku albo przed nim, gdy n jest ujemne.

Liczby ujemne są zaokrąglane od zera, a przy type 1 – do zera. n leży między −100 a 100.

### ROUNDUP {#fn-roundup}

`ROUNDUP(x, n, [type])`

Zaokrągla x w górę do n cyfr po przecinku albo przed nim, gdy n jest ujemne.

Liczby ujemne są zaokrąglane do zera, a przy type 1 – od zera. n leży między −100 a 100.

### SECH {#fn-sech}

`SECH(x)`

Daje secans hiperboliczny x.

### SIN {#fn-sin}

`SIN(x)`

Daje sinus kąta x w radianach.

x leży między −1,35E10 a 1,35E10.

### SINH {#fn-sinh}

`SINH(x)`

Daje sinus hiperboliczny x.

### SQRT {#fn-sqrt}

`SQRT(x)`

Daje pierwiastek kwadratowy x, dla x równego co najmniej 0.

### TAN {#fn-tan}

`TAN(x)`

Daje tangens kąta x w radianach.

### TANH {#fn-tanh}

`TANH(x)`

Daje tangens hiperboliczny x.

## Funkcje Select {#select-functions}

### SELECT {#fn-select}

`SELECT(values, search, key, …)`

Szuka klucza w zakresie search i daje wartość z tej samej pozycji zakresu values.

Klucz musi pasować do dokładnie jednej komórki.

### SELECTAVG {#fn-selectavg}

`SELECTAVG(values, search, key, …)`

Daje średnią wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTCOUNT {#fn-selectcount}

`SELECTCOUNT(values, search, key, …)`

Daje liczbę niepustych komórek na pozycjach, na których zakres search zawiera jeden z kluczy.

### SELECTMAX {#fn-selectmax}

`SELECTMAX(values, search, key, …)`

Daje największą z wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTMIN {#fn-selectmin}

`SELECTMIN(values, search, key, …)`

Daje najmniejszą z wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTSTD {#fn-selectstd}

`SELECTSTD(values, search, key, …)`

Daje odchylenie standardowe populacji wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTSTDS {#fn-selectstds}

`SELECTSTDS(values, search, key, …)`

Daje odchylenie standardowe próby wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTSUM {#fn-selectsum}

`SELECTSUM(values, search, key, …)`

Sumuje wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTVAR {#fn-selectvar}

`SELECTVAR(values, search, key, …)`

Daje wariancję populacji wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

### SELECTVARS {#fn-selectvars}

`SELECTVARS(values, search, key, …)`

Daje wariancję próby wartości na pozycjach, na których zakres search zawiera jeden z kluczy.

Komórki z tekstem liczą się jako 0; puste komórki są pomijane.

## Funkcje Special {#special-functions}

### CELLNAME {#fn-cellname}

`CELLNAME(category, …)`

Daje jako tekst nazwy elementów obliczanej komórki w podanych kategoriach, połączone dwukropkami.

Nazwy kategorii zapisuje się jako tekst, np. "Region".

### CHOOSE {#fn-choose}

`CHOOSE(x, list)`

Daje wartość na pozycji x listy, licząc od 0: x = 0 daje pierwszą wartość listy.

### ERR {#fn-err}

`ERR`

Daje wartość Error.

### GETCELL {#fn-getcell}

`GETCELL(worksheet, cellname)`

Daje zawartość komórki, której nazwa jest w tekście, np. "Sprzedaż:Czerwiec".

Pusta nazwa arkusza ("") oznacza bieżący arkusz.

### INFO {#fn-info}

`INFO(attribute)`

Daje informację o programie.

"release" daje jego wersję, "osversion" – wersję macOS, "recalc" – Automatic albo Manual, "numfile" – liczbę arkuszy modelu, "directory" – folder dokumentu.

### ITEMCOUNT {#fn-itemcount}

`ITEMCOUNT(name)`

Daje liczbę składników kategorii albo grupy, której nazwa jest w tekście.

Liczy się tylko najwyższy poziom; element liczy się jako 1.

### ITEMNAME {#fn-itemname}

`ITEMNAME(name, position)`

Daje nazwę składnika na danej pozycji, licząc od 1, w kategorii albo grupie, której nazwa jest w tekście.

### LOOKUP {#fn-lookup}

`LOOKUP(key, search, values)`

Szuka klucza w zakresie posortowanym rosnąco i daje wartość z tej samej pozycji innego zakresu.

Używana jest ostatnia pozycja nie większa od klucza.

### NA {#fn-na}

`NA`

Daje wartość NA, oznaczającą wartość niedostępną.

## Funkcje Statistical {#statistical-functions}

### AVG {#fn-avg}

`AVG(list)`

Daje średnią wartości z listy.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### BINOMIAL {#fn-binomial}

`BINOMIAL(trials, successes, p, [type])`

Daje prawdopodobieństwo określonej liczby sukcesów w określonej liczbie prób, z których każda kończy się sukcesem z prawdopodobieństwem p.

Przy type 0 (zwykłym) daje prawdopodobieństwo dokładnie tylu sukcesów, przy 1 – najwyżej tylu, przy 2 – co najmniej tylu.

### CHIDIST {#fn-chidist}

`CHIDIST(x, df, [type])`

Daje rozkład chi-kwadrat o df stopniach swobody.

Przy type 0 (zwykłym) daje prawdopodobieństwo wartości większej od x; przy type 1 traktuje x jako prawdopodobieństwo i daje wartość.

### COMBIN {#fn-combin}

`COMBIN(n, r)`

Daje liczbę sposobów wybrania r rzeczy z n, bez względu na kolejność.

### COUNT {#fn-count}

`COUNT(list)`

Daje liczbę niepustych komórek na liście.

### FDIST {#fn-fdist}

`FDIST(x, df1, df2, [type])`

Daje rozkład F o df1 i df2 stopniach swobody.

Przy type 0 (zwykłym) daje prawdopodobieństwo wartości większej od x; przy type 1 traktuje x jako prawdopodobieństwo i daje wartość.

### MAX {#fn-max}

`MAX(list)`

Daje największą wartość z listy.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### MEDIAN {#fn-median}

`MEDIAN(list)`

Daje środkową wartość listy; przy parzystej liczbie wartości – średnią dwóch środkowych.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### MIN {#fn-min}

`MIN(list)`

Daje najmniejszą wartość z listy.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### NORMAL {#fn-normal}

`NORMAL(x, [mean], [std], [type])`

Daje rozkład normalny o podanej średniej i odchyleniu standardowym (0 i 1, gdy są pominięte).

Przy type 0 (zwykłym) daje prawdopodobieństwo wartości nie większej od x; przy type 1 traktuje x jako prawdopodobieństwo i daje wartość.

### PERMUT {#fn-permut}

`PERMUT(n, r)`

Daje liczbę sposobów ułożenia r rzeczy z n, z uwzględnieniem kolejności.

### PUREAVG {#fn-pureavg}

`PUREAVG(list)`

Daje średnią wartości z listy, pomijając komórki z tekstem i puste komórki.

### PURECOUNT {#fn-purecount}

`PURECOUNT(list)`

Daje liczbę komórek na liście zawierających liczbę, Error albo NA.

### PUREMAX {#fn-puremax}

`PUREMAX(list)`

Daje największą wartość z listy, pomijając komórki z tekstem i puste komórki.

### PUREMIN {#fn-puremin}

`PUREMIN(list)`

Daje najmniejszą wartość z listy, pomijając komórki z tekstem i puste komórki.

### PURESTD {#fn-purestd}

`PURESTD(list)`

Daje odchylenie standardowe populacji na liście, pomijając komórki z tekstem i puste komórki.

### PURESTDS {#fn-purestds}

`PURESTDS(list)`

Daje odchylenie standardowe próby na liście, pomijając komórki z tekstem i puste komórki.

### PUREVAR {#fn-purevar}

`PUREVAR(list)`

Daje wariancję populacji na liście, pomijając komórki z tekstem i puste komórki.

### PUREVARS {#fn-purevars}

`PUREVARS(list)`

Daje wariancję próby na liście, pomijając komórki z tekstem i puste komórki.

### RANK {#fn-rank}

`RANK(x, range, [order])`

Daje pozycję x wśród wartości zakresu.

Przy order 0 (zwykłym) liczy od największej, przy 1 – od najmniejszej; równe wartości dzielą jedną pozycję. x musi być jedną z wartości, a każda komórka zakresu musi zawierać liczbę.

### SKEWNESS {#fn-skewness}

`SKEWNESS(range, [type])`

Daje miarę asymetrii wartości zakresu względem ich średniej.

Przy type 0 (zwykłym) dla populacji, przy type 1 – dla próby; mniej niż trzy wartości dają NA.

### STD {#fn-std}

`STD(list)`

Daje odchylenie standardowe populacji na liście.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### STDS {#fn-stds}

`STDS(list)`

Daje odchylenie standardowe próby na liście.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### SUM {#fn-sum}

`SUM(list)`

Sumuje wartości z listy.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### SUMPRODUCT {#fn-sumproduct}

`SUMPRODUCT(list)`

Mnoży komórki zakresów o tym samym kształcie pozycja po pozycji i sumuje iloczyny.

Komórki z tekstem i puste komórki liczą się jako 0.

### SUMSQ {#fn-sumsq}

`SUMSQ(list)`

Sumuje kwadraty wartości z listy.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### TDIST {#fn-tdist}

`TDIST(x, df, [type], [tails])`

Daje rozkład t Studenta o df stopniach swobody.

Przy type 0 (zwykłym) daje prawdopodobieństwo wartości leżącej dalej niż x; przy type 1 traktuje x jako prawdopodobieństwo i daje wartość. Argument tails wynosi 1 albo 2 (zwykle).

### VAR {#fn-var}

`VAR(list)`

Daje wariancję populacji na liście.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

### VARS {#fn-vars}

`VARS(list)`

Daje wariancję próby na liście.

Komórki z tekstem liczą się jako 0; puste komórki zakresu są pomijane.

## Funkcje String {#string-functions}

### CHAR {#fn-char}

`CHAR(x)`

Daje znak o kodzie x.

### CODE {#fn-code}

`CODE(string)`

Daje kod pierwszego znaku tekstu.

### EXACT {#fn-exact}

`EXACT(string1, string2)`

Daje 1, gdy dwa teksty są dokładnie takie same, łącznie z wielkością liter, znakami diakrytycznymi i spacjami, a 0 w przeciwnym razie.

### FIND {#fn-find}

`FIND(search, lookup, start)`

Daje pozycję pierwszego wystąpienia tekstu search w tekście lookup, szukając od pozycji start.

Pozycje liczy się od 0; wielkość liter ma znaczenie.

### LEFT {#fn-left}

`LEFT(string, n)`

Daje pierwsze n znaków tekstu.

### LENGTH {#fn-length}

`LENGTH(string)`

Daje liczbę znaków tekstu.

### LOWER {#fn-lower}

`LOWER(string)`

Daje tekst zapisany małymi literami.

### MID {#fn-mid}

`MID(string, start, n)`

Daje n znaków tekstu od pozycji start, licząc od 0.

### N {#fn-n}

`N(range)`

Daje liczbę z pierwszej komórki zakresu albo 0, gdy komórka zawiera tekst lub jest pusta.

### PROPER {#fn-proper}

`PROPER(string)`

Daje tekst, w którym każde słowo zaczyna się wielką literą, a pozostałe litery są małe.

### REPEAT {#fn-repeat}

`REPEAT(string, n)`

Daje tekst powtórzony n razy.

### REPLACE {#fn-replace}

`REPLACE(original, start, n, new)`

Zastępuje n znaków tekstu original od pozycji start, licząc od 0, tekstem new.

### RIGHT {#fn-right}

`RIGHT(string, n)`

Daje ostatnie n znaków tekstu.

### S {#fn-s}

`S(range)`

Daje tekst z pierwszej komórki zakresu albo pusty tekst, gdy komórka zawiera liczbę lub jest pusta.

### STRING {#fn-string}

`STRING(x, n)`

Daje liczbę x jako tekst z n cyframi po przecinku (od 0 do 15).

### TRIM {#fn-trim}

`TRIM(string)`

Daje tekst bez spacji na początku i na końcu, z pojedynczymi spacjami między słowami.

### UPPER {#fn-upper}

`UPPER(string)`

Daje tekst zapisany wielkimi literami.

### VALUE {#fn-value}

`VALUE(string)`

Daje liczbę zapisaną w tekście, np. "$32.85", "85%" albo "45 7/8".

Pusty tekst daje 0.

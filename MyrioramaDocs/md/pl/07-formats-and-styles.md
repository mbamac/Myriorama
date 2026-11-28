<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Formaty i style {#formats-and-styles}

Formaty i style zmieniają wygląd komórek, nazw elementów i linii, nie zmieniając danych. Zaznacz komórki lub nazwy elementów, a potem użyj menu Format, paska narzędzi, paska stanu albo karty Style w inspektorze.

Style należą do arkusza i obowiązują we wszystkich jego widokach. Żeby nadać widokowi własne style, wyłącz Apply styles to all views na karcie View w inspektorze. Zobacz [Ustawienia widoku](06-views.md#view-settings).

## Formaty liczbowe {#number-formats}

Format liczbowy określa, jak wyglądają liczby, daty i godziny. Wybierz polecenie Format > Number Format, kliknij Number Format na pasku narzędzi, użyj menu podręcznego formatu liczbowego na pasku stanu, użyj pola Number format na karcie Style albo kliknij komórkę z klawiszem Control i wybierz Number Format:

- General – pokazuje wartość bez zmian.
- Number – liczba z ustawieniami poniżej. Wybierz Decimal places (od 0 do 15) i włącz lub wyłącz:
  - Currency – dodaje symbol waluty twojego regionu.
  - Thousands separator – dzieli cyfry na grupy tysięcy. Niedostępne razem z opcją Scientific.
  - Negative in parentheses – pokazuje liczby ujemne w nawiasach zamiast ze znakiem minus.
  - Scientific – pokazuje liczbę z wykładnikiem, np. `1,5E+03`.
  - Percent – pokazuje wartość pomnożoną przez 100, ze znakiem procentu.

  Opcje Currency, Scientific i Percent wykluczają się nawzajem.
- Date/Time – wbudowane formaty daty i godziny, twoje własne formaty daty i godziny oraz formaty daty i godziny twojego regionu (daty krótkie, średnie i długie; godziny krótkie i średnie).
- Custom – wbudowane formaty liczbowe i twoje własne formaty liczbowe.

Separator dziesiętny, separator tysięcy i symbol waluty w formacie Number zależą od ustawień regionu. Gdy w oknie Settings jest włączone Auto-format cells, komórka w formacie General przyjmuje format wpisanej treści, np. `1.200 PLN` lub `25-Sep-93`. Zobacz [Wprowadzanie danych](03-data.md#entering-data).

## Kody formatów {#format-codes}

Żeby zdefiniować własne formaty, wybierz polecenie Worksheet > Edit Formats… albo Edit Formats… na końcu podmenu Date/Time i Custom. Okno dialogowe Formats wymienia kody formatów; kody wbudowane są szare i nie można ich usunąć. Wpisz kod w polu New format. Podgląd pod polem pokazuje wartość aktywnej komórki w tym formacie; gdy aktywna komórka nie zawiera liczby, pokazuje bieżącą datę i godzinę dla kodu daty albo 1234,5 dla kodu liczbowego. Gdy kodu nie można użyć, zamiast podglądu pojawia się komunikat. Kliknij Add albo naciśnij Return w polu, żeby dodać kod; zaznacz kod i kliknij Delete, żeby go usunąć. Kliknij Done, żeby zachować zmiany; poprawny kod wpisany, ale niedodany, też zostaje dodany. Twoje formaty są zapisywane razem z modelem.

Kod jest kodem liczbowym, gdy zawiera `0` lub `9` poza cudzysłowem albo nie zawiera kodów daty ani godziny; w przeciwnym razie jest kodem daty i godziny.

W obu rodzajach kodów znaki, które nie są kodami, są pokazywane bez zmian, np. `$` w `$,0.00`. Żeby pokazać znak, który inaczej byłby kodem, poprzedź go ukośnikiem wstecznym (`\0`) albo ujmij tekst w cudzysłów (`"units"`).

### Kody liczbowe {#number-codes}

| Kod | Znaczenie |
|---|---|
| `0` | Cyfra, pokazywana także wtedy, gdy jest zerem wiodącym lub końcowym. |
| `9` | Cyfra, pomijana, gdy jest zerem wiodącym lub końcowym. |
| `.` | Separator dziesiętny twojego regionu, pokazywany, gdy widać co najmniej jedną cyfrę części ułamkowej. |
| `,` | W dowolnym miejscu kodu przed kropką dziesiętną: dzieli cyfry na grupy tysięcy separatorem twojego regionu. |
| `%` | Pokazuje wartość pomnożoną przez 100, a po niej `%`. |
| `E+0`, `E-0`, `e+0`, `e-0` | Pokazuje wykładnik. Z `+` wykładnik zawsze ma znak; z `-` znak mają tylko wykładniki ujemne. Liczba zer określa najmniejszą liczbę cyfr wykładnika. |

Kod może mieć do trzech sekcji rozdzielonych średnikami: dla liczb dodatnich, dla zera i dla liczb ujemnych. Przy dwóch sekcjach pierwsza dotyczy zera i liczb dodatnich, a druga liczb ujemnych. Liczby ujemne we własnej sekcji są pokazywane bez znaku minus, więc możesz napisać `0;(0)`.

Wbudowane kody liczbowe: `0`, `0.00`, `0%`, `0.00%`, `0E+00`, `0.00E+00`, `0e+00`, `0.00e+00`, `$,0;($,0)` i `$,0.00;($,0.00)`.

### Kody daty i godziny {#date-time-codes}

| Kod | Pokazuje |
|---|---|
| `d`, `dd` | Dzień miesiąca: `5`, `05` |
| `Mo`, `MMo` | Numer miesiąca: `3`, `03` |
| `Mon` | Skrót nazwy miesiąca: `Mar` |
| `Month` | Nazwę miesiąca: `March` |
| `Wday` | Skrót nazwy dnia tygodnia: `Mon` |
| `Weekday` | Nazwę dnia tygodnia: `Monday` |
| `yy` | Rok: dwie cyfry dla lat 1900–1999, w pozostałych przypadkach cztery cyfry |
| `yyyy` | Rok: cztery cyfry |
| `h`, `hh` | Godzinę: `9`, `09` |
| `Mi`, `MMi` | Minuty: `5`, `05` |
| `s`, `ss` | Sekundy: `5`, `05` |
| `AMPM` | AM lub PM; przy tym kodzie godziny są liczone od 1 do 12 |

Wielkość liter w kodach nie ma znaczenia; wyjątkiem są kody nazw, w których wielkość liter kodu określa wielkość liter nazwy: `mon` pokazuje `mar`, `Mon` – `Mar`, a `MON` – `MAR`. Nazwy miesięcy i dni tygodnia są zawsze po angielsku. `m` i `mm` oznaczają minuty, gdy poprzedzający je kod, oddzielony od nich tylko separatorami, jest kodem godziny; w przeciwnym razie oznaczają miesiąc.

Wbudowane kody daty i godziny: `Mo/d/yy`, `Mo/d`, `d-Mon-yy`, `d-Mon`, `Mon-yy`, `Month d, yyyy`, `Weekday, Month d, yyyy`, `h:MMi AMPM`, `h:MMi:SS AMPM`, `HH:MMi`, `HH:MMi:SS` i `Mo/d/yy h:MMi AMPM`.

## Czcionki {#fonts}

- Wybierz polecenie Format > Bold, Italic lub Underline albo kliknij je na pasku narzędzi, żeby włączyć lub wyłączyć wyróżnienie. Format > Strikethrough nie ma przycisku na pasku narzędzi.
- Wybierz polecenie Format > Font > Family, żeby wybrać rodzinę czcionek, albo System, żeby użyć czcionki systemowej.
- Wybierz polecenie Format > Font > Size, żeby wybrać rozmiar, albo ustaw dowolny rozmiar od 6 do 72 punktów na karcie Style.
- Wybierz polecenie Format > Font > Show Fonts, żeby otworzyć okno Fonts.

Menu podręczne czcionki na pasku stanu pokazuje i zmienia czcionkę zaznaczenia. Nowe modele, nowe arkusze i arkusze zaimportowane z tekstu używają czcionki domyślnej ustawionej w oknie Settings.

## Kolory {#colors}

Na karcie Style, w sekcji Colors:

- Text color – Automatic dostosowuje się do jasnego lub ciemnego wyglądu; możesz też wybrać kolor z palety lub z próbnika kolorów.
- Fill color – None albo kolor z palety lub z próbnika kolorów.

Paleta pokazuje osiem kolorów własnych ustawionych w oknie Settings. Zobacz [Ustawienia](12-settings.md#custom-colors).

## Linie {#lines}

Na karcie Style, w sekcji Lines, wybierz w polu Apply to, które linie zmienić, a potem ustaw ich Line style i Line color.

- Gdy zaznaczone są komórki, Apply to oferuje Selected item.
- Gdy zaznaczone są nazwy elementów, Apply to oferuje Selected item, All grid lines at this level i Divider line at this level.
- Gdy zaznaczona jest cała tabela, Apply to oferuje All grid lines, All divider lines, Top & bottom border i Left & right border.

Style linii: None, Thin, Medium, Thick, Double, Dashed, Dotted i Dash-dot. Wartość Automatic w polu Line color używa systemowego szarego koloru linii siatki.

## Wyrównanie {#alignment}

Wybierz polecenie Format > Alignment albo użyj pola Alignment na karcie Style:

- Smart – liczby do prawej, tekst do lewej.
- Left, Center, Right – wyrównują w ten sposób wszystkie wartości.

## Szerokości kolumn i wysokości wierszy {#sizes}

Przeciągnij krawędź nazwy elementu, żeby zmienić szerokość kolumny lub wysokość wiersza; podczas przeciągania pasek stanu pokazuje rozmiar. Gdy zaznaczonych jest kilka elementów, zmieniają się wszystkie. Kliknij dwukrotnie krawędź, żeby dopasować rozmiar do zawartości. Przeciągnięcie do rozmiaru mniejszego niż 3 punkty ukrywa element; pasek stanu pokazuje wtedy Hide. Rozmiary są pokazywane w jednostkach ustawionych w oknie Settings.

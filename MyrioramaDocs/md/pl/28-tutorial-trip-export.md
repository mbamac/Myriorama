<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Podróż 4: Eksport i udostępnianie {#tutorial-trip-export}

W tej ostatniej lekcji oglądasz dwa arkusze obok siebie, eksportujesz budżet do pliku CSV, który odczytają inne programy, i oglądasz podgląd modelu w Finderze. Zacznij od modelu Podróż z lekcji [Budżet w innym arkuszu](27-tutorial-trip-budget.md), z widocznym arkuszem Budżet.

## Otwórz arkusz w drugim oknie {#trip-second-window}

Drugie okno pokazuje inną część tego samego modelu, więc możesz obserwować jeden arkusz, zmieniając drugi.

1. Na pasku bocznym kliknij z klawiszem Command wiersz zaczynający się od Podróż. Arkusz Podróż otwiera się we własnym oknie, a na pasku bocznym pierwszego okna ikona okna oznacza, że Podróż jest otwarty w innym oknie. Jeśli nowe okno otworzy się jako karta, wybierz Window > Move Tab to New Window.
2. Jeśli pierwsze okno też pokazuje teraz Podróż, kliknij na jego pasku bocznym wiersz zaczynający się od Budżet.
3. W nowym oknie kliknij komórkę na przecięciu 10.05.2026 i Transport, wpisz `20` i naciśnij Return.
4. Spójrz na pierwsze okno, które pokazuje Budżet. Komórka Wydane elementu Transport pokazuje teraz 160, a jego komórka Pozostało – -10.
5. Zamknij drugie okno poleceniem File > Close.

Oba okna pokazywały ten sam model. Edit > Undo w którymkolwiek z nich cofa zmiany wprowadzone w obu oknach.

## Wyeksportuj budżet {#trip-export}

Export Text zapisuje do pliku tekstowego widok pokazany w oknie.

1. Upewnij się, że okno pokazuje arkusz Budżet.
2. Wybierz File > Export Text….
3. Upewnij się, że pole Item names jest zaznaczone, a pole Formatted values – odznaczone.
4. W polu Scope zaznacz Current view.
5. W polu Delimiter wybierz Comma.
6. Kliknij Export. Otwiera się okno zapisu z nazwą `Podróż.csv`.
7. Wybierz folder i kliknij Save.

Plik ma po jednym wierszu na każdy wiersz widoku, a na początku nazwy kolumn:

```
Wydatek,Planowane,Wydane,Pozostało
Hotel,700,520,180
Posiłki,300,285,15
Transport,150,160,-10
Muzea,100,90,10
```

Otworzą go inne programy kalkulacyjne.

## Obejrzyj model w Finderze {#trip-quick-look}

Szybki przegląd pokazuje model bez otwierania programu Myriorama.

1. W programie Myriorama wybierz File > Save, żeby plik zawierał wszystkie twoje zmiany.
2. W Finderze zaznacz plik `Podróż.myriorama`.
3. Naciśnij Spację.

Podgląd pokazuje każdy widok modelu jako stronę, zaczynając od widoku pokazanego ostatnio w oknie. Naciśnij Spację ponownie, żeby go zamknąć.

## Co dalej {#trip-whats-next}

Dane są zaimportowane i rozszerzone o daty i formuły, dwa arkusze są połączone, a wynik udostępniony. Więcej znajdziesz tu:

- [Pliki](13-files.md) – wszystkie opcje Import Text i Export Text oraz Szybki przegląd.
- [Formuły](04-formulas.md#other-worksheets) – odwołania do innych arkuszy.
- [Widoki](06-views.md#open-in-new-window) – części modelu we własnych oknach.
- [Skróty klawiszowe](14-keyboard-shortcuts.md) – szybsza praca z klawiaturą.

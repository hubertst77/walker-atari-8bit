# Strategia renderowania Walker — Atari 8-bit PAL

Stan odniesienia: 0.2.4-stage1. Plansza i HUD są obecnie w ANTIC E, pole gry ma 160 × 144 piksele logiczne, po 40 bajtów na wiersz. Są dwa bufory po 5760 bajtów, statyczne tło zmieniane po fali i maksymalnie sześciu aktywnych przeciwników/pojazdów. P0 jest celownikiem, PMG ma już przydzielone $9800–$9FFF, a DLI obsługuje kolory HUD. Są to fakty obecnego kodu, nie wyniki proponowanych eksperymentów.

## Porównanie opcji

| Opcja | Obraz i pamięć pola gry 160/320 × 144 | Korzyść i koszt | Wniosek |
| --- | --- | --- | --- |
| ANTIC E, obecny | 160 × 144, 2 bity na piksel, 40 B/wiersz, 5760 B/bufor | Zachowuje 4 kolory. Najmniejsza zmiana kodu i zasobów. | Linia odniesienia i wersja grywalna. |
| GR.8, ANTIC F | 320 × 144, 1 bit na piksel, 40 B/wiersz, 5760 B/bufor | Wyższa rozdzielczość pozioma i dwie jasności, ale ta sama liczba bajtów wiersza co E. Sprite o tej samej szerokości fizycznej też potrzebuje podobnej liczby bajtów; ewentualny zysk z uproszczonej maski trzeba zmierzyć. | Oddzielny prototyp wizualny; nie zakładać automatycznego wzrostu FPS. |
| ANTIC C | 160 × 144, 1 bit na piksel, 20 B/wiersz, 2880 B/bufor | Ten sam rozmiar piksela poziomo co E, dwa kolory zamiast czterech. O połowę mniej danych bufora i pobrań bitmapy dla pola gry; wymaga konwersji grafiki i blittera. HUD może pozostać w E. | Najbardziej bezpośredni eksperyment monochromatyczny pod kątem CPU/pamięci. |
| ANTIC D | 160 × 72 logiczne wiersze na 144 liniach TV, 2 bity/piksel, 40 B/wiersz, 2880 B/bufor | Zachowuje cztery kolory, ale ma dwukrotnie mniejszą rozdzielczość pionową. Dane bitmapy są pobierane dla pierwszej z dwóch linii; trzeba przeliczyć sprite'y i współrzędne. | Prototyp alternatywny, jeśli utrata pionowych detali jest akceptowalna. |
| ANTIC 4 | 4 × 8 pikseli gry na znak, 128 kształtów w jednym zestawie | Mapa znaków jest mała, ale każda linia pobiera dane glifów, a pierwsza linia także kody znaków. Ruchome obiekty i grafika wymagają znaków dynamicznych i pamięci zestawów. | Analizować selektywnie; nie zakładać, że DMA lub pamięć całkowita będą mniejsze. |

Dla obecnych stripów zliczono dokładne, bezstratne fragmenty 4 × 8 pikseli (bez redukcji palety i bez rezerwacji znaków na sprite'y). Zależnie od fragmentu ekranu BERLINA ma 362–371 różnych fragmentów na 400 pól panoramy, BERLINB 349–359. Jeden zestaw 128 znaków nie wystarczy do bezstratnego przedstawienia całej panoramy. Zachłanne dzielenie kolejnych pasów obrazu na zestawy do 128 kształtów dało 3–4 zestawy, co jest przykładowym podziałem, a nie dowodem minimum ani kompletnym projektem pamięci. Zestawy zajmują po 1 KB i nie uwzględniają znaków potrzebnych ruchomym obiektom. Zmiana CHBASE przez DLI może przełączać zestawy pasami, ale zużywa czas CPU.

Źródła: [tabela instrukcji ANTIC](https://user.xmission.com/~trevin/atari/antic_insns.html), [Altirra Hardware Reference — DMA ANTIC](https://lira.epac.to/DOCS-TECH/Retro%20Archives/ATARI%20Archive/Altirra%20Hardware%20Reference%20%282018-08-12%29.pdf), [DLI i zestawy znaków](https://playermissile.com/dli_tutorial/).

## PMG i DLI

1. Zostawić obecny renderer jako punkt odniesienia. Zmierzyć osobno koszt Walkera, przeciwników, odtwarzania tła i oczekiwania na VBL w scenie z sześcioma przeciwnikami i w fali 2/4.
2. W osobnym wariancie zachować celownik na P0, a P1–P3 przeznaczyć na Walkera. Trzy normalne playery obejmują łącznie 24 piksele ANTIC E, ale każdy ma jeden kolor na danej linii. Trzeba przygotować i ocenić uproszczone klatki robota, priorytet wobec tła, miganie po trafieniu i koszt kopiowania animacji. Istniejący 2 KB obszar PMG może pomieścić te dane; zgodność z mapą i resztą gry wymaga testu.
3. Osobno sprawdzić alternatywę: użycie P1–P3 dla wybranych obiektów na różnych wysokościach, z ponownym ustawianiem pozycji przez DLI. Obiekty na tych samych liniach rywalizują o kanały; przepełnienie musi bezpiecznie wracać do sprite'ów programowych. Pociski mają podobne ograniczenia; nie wolno zakładać dowolnej liczby niezależnych pocisków z czterech missiles.
4. Zmierzyć czas DLI/PMG razem z ANTIC DMA. W aktualnej konfiguracji `SDMCTL=$3E` DMA playerów i missiles jest już włączone; wykorzystanie ich danych nie oznacza automatycznie kolejnego pełnego kosztu włączenia DMA, ale aktualizacja kształtów i przerwania kosztują CPU. Zachować DLI palety HUD, rejestry i poprawne przełączanie podwójnego bufora.

Źródła: [Player/Missile i multipleksowanie pionowe](https://playermissile.com/dli_tutorial/), [atari reference — rodzaje DMA](https://strotmann.de/~cas/Infothek/AtariTechnicalReferenceNotes/Hardware_part2.PDF).

## Kolejność doświadczeń

1. Najpierw utrzymać 0.2.4 jako bezpieczny punkt odniesienia; sprawdzić rzeczywiste czasy klatek, reakcję wejścia, oba formaty i scenę bossa, obok aktualnego benchmarku fal.
2. W izolowanych kopiach wykonać małe, porównywalne prototypy: ANTIC C + PMG oraz ANTIC F (GR.8) + PMG; równolegle pod względem kryteriów porównać możliwą wersję ANTIC D. Obiektom zachować zbliżoną wielkość fizyczną, liczbę, zachowanie i obciążenie, zamiast uzyskiwać wynik przez ich usunięcie.
3. Dla każdej wersji sprawdzić HUD, kolizje, wszystkie typy obiektów, celownik, kolejkę fali, przejście BERLINB i pociąg. Pomiar obejmuje średnią, rozkład czasu klatek w VBL i opóźnienie wejścia w typowej oraz ciężkiej walce. Wskaźnik odświeżania emulatora nie jest liczbą klatek gry.
4. Porównać zrzuty i pamięć: zakres kodu/BSS poniżej $9800, brak kolizji z PMG, poprawne granice 4 KB oraz ATR/XEX 64 KB. Wybrać wersję po porównaniu płynności i czytelności obrazu. Nie przyjmować jednej wartości FPS za obowiązkowy standard platformy.
5. Dopiero po ustabilizowaniu walki wrócić, na życzenie, do projektu płynnego przewijania LMS/HSCROL. Do tego czasu obowiązują nieruchome tła i przeskok po fali.

# Zadanie dla Claude Code — WALKER Atari 8-bit, kontynuacja GR.8

Przejmujesz rozwój natywnej gry na Atari 800XL/65XE 64 KB PAL. Odpowiadaj po polsku. Pracuj samodzielnie w małych iteracjach, implementuj, kompiluj, testuj, oglądaj wyniki i poprawiaj błędy. Kontynuuj do przejęcia pracy przez użytkownika lub Codex, wyczerpania uzgodnionego zakresu albo rzeczywistej blokady. Nie znasz czasu odnowienia limitu Codex. Nie czekaj bezczynnie ani nie uruchamiaj nieskończonej pętli. Po każdym stabilnym wydaniu zostaw stan umożliwiający natychmiastowe przejęcie. Jeżeli otrzymasz polecenie przekazania pracy, zakończ bezpiecznie aktualny zapis, podaj stan i zatrzymaj edycje.

## 1. Właściwa kopia na Macu Huberta

Pracuj w /Users/hubert/Desktop/walker/walker-gr8. Punkt przekazania to 0.2.5-gr8.3. Najpierw porównaj VERSION, daty, aktualne źródła i releases/. Jeżeli jest nowsza wersja, zachowaj jej zmiany i ustal bieżący stan. Katalog w chwili przekazania nie miał własnego .git. Nie przywracaj kodu z GitHuba, nie nadpisuj nowszej pracy, nie publikuj ani nie wykonuj push. Katalog build/Walker-GR8 jest rozpakowaną starszą kopią. Nie edytuj go. Przed zmianami zrób kopię roboczych źródeł poza build/. Nie edytuj równolegle z innym agentem tych samych plików.

- Ostatnia zamrożona wersja znajduje się w releases/0.2.5-gr8.3/. Zachowaj też releases/0.2.5-gr8.2/.
- ../walker-antigravity-audit to osobna wersja kolorowa 0.2.5-stage1. Pozostaw ją bez zmian.
- ../walker_itch_v7 i ../walker_mech_art, ../walker_mech_concept* zawierają materiały użytkownika do porównania zachowania i grafiki. Zweryfikuj zawartość przed użyciem.
- Czytaj najpierw VERSION, docs/GR8.md, początek docs/STAN_PROJEKTU.md, CHANGELOG.md, Makefile, src/walker.pas, src/wsound.pas, tools/gr8.py, tests/ i tools/benchmark_fps.py. Starsze wpisy o kolorach i dawnych celach FPS są historyczne. Przy wątpliwościach sprawdź wygenerowane build/walker.a65 i build/walker.lst. Jednorazowe skrypty w build/ są pozostałościami po poprzednich iteracjach. Nie stosuj ich do aktualnego kodu.

## 2. Preferencje i cel

Priorytetami są czytelna walka, poczucie masy robota, responsywność sterowania, rozpoznawalni przeciwnicy i efektowny ostrzał. Użytkownik akceptuje około 15 FPS w ciężkich scenach. Nie obcinaj grafiki dla sztywnego celu 25 FPS. Oceniaj też nieregularność klatek i reakcję na wejście. Zachowaj tryb GR.8, statyczną panoramę podczas walki i przeskok o 8 bajtów po oczyszczeniu fali. Bez ciągłego HSCROL. Limit 6 aktywnych jednostek z kolejką, pociski oddzielnie. Nie usuwaj fal, pociągu, wrogów ani sterowania. Z/X to chód, IJKL lub kierunki joysticka to celowanie, SPACE lub trigger to strzał, RETURN restart po zakończeniu. Dla jednoczesnego ruchu i ognia testuj Z/X z triggerem joysticka. Klawiatura POKEY obsługuje jeden bieżący kod klawisza.

## 3. Co już jest gotowe i co sprawdzić dalej

GR.8.3 ma nową kabinę, osiem faz nóg, ruch wstecz odwracający cykl, kroki zależne od fazy i kompensację skoków co bajt. P3 pokazuje dwufazowy błysk wylotowy i lokalne iskry obrażeń. Strzał startuje na końcu lufy, prędkość jest zaokrąglana. Eksplozje mają sześć faz po dwa kroki. Nie wprowadzaj ponownie błysku całej planszy.

Zacznij następne wydanie od 0.2.5-gr8.4, jeśli numer jest wolny. Poniższe zadania są proponowaną kolejnością. Weryfikuj podejrzenia pomiarem i obrazem.

1. Zapisz osiem kolejnych faz chodu w obie strony i serię ognia w Atari800. Obejrzyj powiększenie bez wygładzania. Sprawdź kontakt stóp z drogą, pracę bioder i kolan, połączenie tylnej nogi i przejście do spoczynku. Szczególnie sprawdź trzymanie Z/X po dojściu do granicy. Obecnie faza przestaje rosnąć, a wybór pozy zależy od walkDir. Zadbaj o naturalne zatrzymanie bez wiszącej stopy i zachowaj zrzucanie wspinacza przez Z/X. Sprawdź przesunięcie lufy o piksel, gdy kabina opada.
2. Dopracuj celność. W FirePlayerShot i UpdateGame porównaj punkt wylotu, pozycję P3 i pierwszy widoczny pocisk, także w ruchu. Sprawdź czy pocisk przy bliskim celu i dalekich strzałach nie omija wroga między krokami, czy dzielenie przez 7 nie przesuwa toru i czy jeden pocisk nie niszczy kilku nachodzących celów bez zamierzonego przebicia. Dodaj testy dynamiczne przed korektą. Zachowaj HEAT, przegrzanie i balans tarczy. Rozważ krótki odrzut i różne sygnały trafienia oraz zniszczenia. Nie ukrywaj ostrzału przeciwników.
3. Popraw czytelność małych celów, pozycję żołnierzy względem pojazdów i komunikaty snajpera. Różnicuj małe trafienia, błyski pancerza i wybuchy większych maszyn. Sprawdź priorytet P3 przy jednoczesnym strzale i obrażeniu oraz wygaszanie po śmierci, restarcie i końcu fali. Utrzymaj przejrzyste tło. Poprawiaj POKEY dopiero po sprawdzeniu aktualnych efektów. Używaj materiałów projektu i własnych efektów.
4. Przetestuj normalną grę bez usuwania wrogów, najlepiej doprowadź do przejścia fali, załadunku BERLINB i walki z pociągiem. Oddziel test skryptowy od normalnej rozgrywki. Sprawdź XEX osobno, bo drugi odcinek korzysta z danych ATR przez SIOV. Nie deklaruj pełnej kampanii z samego XEX po samym teście startu.
5. Uzupełnij testy regresji dla nowych efektów, zapisz porównania przed i po, wydaj stabilną paczkę. Jeżeli zostanie czas, kontynuuj następny potwierdzony problem według powyższych priorytetów. Nie zmieniaj architektury bez potrzeby.

## 4. Pułapki sprzętowe

ANTIC F ma 320 × 144, po 40 bajtów na wiersz. Logika ma szerokość 160, jeden krok X to dwa piksele. Blity mają wyrównanie do bajtu. HUD to 24 linie ANTIC E. DLI w $0680 wyzwalają wiersze 45, 79, 128 oraz separator HUD. Zachowaj port BASIC wyłączony. Bufory to $0800/$1000 podział 51 i $A000/$B000 podział 102, dirty list $1E88..$1F67, kod od $2000, BSS musi skończyć się poniżej $9800. GR.8.3 kończy BSS na $9541. PMG $9800, M0–M3 $9B00, P0 celownik, P1/P2 snajperzy, P3 $9F00. HUD $B800, DL $BC00 i $BCB5, ROW_ADDR $BD6A. $E0..$E7 są robocze dla ASM. Zachowuj rejestr X Mad-Pascala. Zwróć uwagę na granice 4 KB ANTIC i zakres indeksów Byte/Word.

Migotanie odtworzono w VM. Przy DLI na wierszu 128 zdarzał się spóźniony WSYNC. Linia 129 miała jasność 14 zamiast 4 w 19 ze 119 ramek. GR.8.3 pozostawia pod obiektami czarne tło w 128 i 129, drogę od 130, pasy 134. Usunięto globalne rozjaśnianie COLOR2. W teście 8 par pikseli na ramkę przez 119 ramek uzyskano 0/952 odchyleń dla ATR i dla XEX. Test dotyczy lewego wycinka. Sprawdź też resztę ekranu, uwzględniając trafienia i efekty. Nie wracaj do wzoru $AA pod stopami. Generator tools/gr8.py odtwarza dane z art/base.inc i grafik Berlin. WALKER_0 zawiera postój i wspólną górę, WALKER_1..4 po dwie połówki nóg 24 × 6 bajtów z maskami. Nie zmieniaj ręcznie wygenerowanych plików bez odtworzenia zmian w generatorze.

## 5. Komendy na Macu mini

```bash
cd /Users/hubert/Desktop/walker/walker-gr8
export TOOLCHAIN=/tmp/walker-toolchain
make assets && make build && make smoke && make emu-pmg && make emu-controls && make emu-regression
```

make emu-pmg zawiera make emu. Potrzebne są Mad-Pascal, MADS, Python 3 z Pillow, Atari800, SDL2 i kompilator C. Jeżeli /tmp zostało wyczyszczone, obejrzyj scripts/build_local.sh i odtwórz toolchain. W długich niezależnych testach wykorzystaj wszystkie rdzenie M4. Nie przebudowuj podczas pomiaru, ponieważ listing i binaria muszą sobie odpowiadać. Przy równoległych testach sprawdź status każdego procesu i jego log, samo wait nie wystarcza.

```bash
for medium in atr xex; do
  for scene in '' --wave4 --train; do
    python3 tools/benchmark_fps.py build/walker.lst "build/walker.$medium" $scene
  done
done
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr --wave4 --timing
python3 tools/compare_scenes.py
```

Najpierw zachowaj stare build/scenes i logi. compare_scenes.py wymaga sąsiedniego walker-antigravity-audit, tworzy zrzuty F10, samo nie porównuje z poprzednim GR.8. Uaktualnij etykiety, ścieżki i logi galerii dla bieżącego wydania. Pomiar to 60 iteracji, FPS = 3000 / przyrost RTCLOK w PAL. Monitor wstawia wejście do RAM. Fala 4 i pociąg używają BERLINA i pomijają SIO. W gr8.3 uzyskano 24,39 FPS na starcie, 23,62 w zagęszczonej scenie z chodem i ogniem, 18,07 w fali 4 z chodem i ogniem, 19,48 przy pociągu z chodem i ogniem. Same strzały w fali 4 dały 18,63. Kontroluj też stan końcowy, bo trafienia zmieniają obciążenie.

## 6. Obowiązkowo sprawdź dwa środowiska

A. Tymczasowa VM Linux ARM64 uruchamiana przez Apple Virtualization. To osobne środowisko od Homebrew Atari800 na Macu. Zawiera rdzeń libatari800 7.2.1, bez sieci i dysku hosta. Na tym Macu wykonaj po kompilacji z katalogu projektu:

```bash
bash tests/vm/pack.sh
(cd /tmp/walkervm && ./vm) >build/vm-current.log 2>&1
tail -18 build/vm-current.log
grep -c 'VM test status 0' build/vm-current.log
```

Oczekuj dwóch statusów 0, obu startów, reakcji Z/X, HEAT, P3, zerowej liczby odchyleń drogi i pomiaru 60 kroków. Wyjście procesu VM samo nie dowodzi sukcesu. tests/vm/pack.sh pobiera symbole z aktualnego listingu. Pliki /tmp są nietrwałe. Instrukcja odtworzenia jest w tests/vm/README.md. Jeśli VM nie działa, podaj konkretną przyczynę i kontynuuj pozostałe testy.

B. W osobnej karcie Chrome otwórz https://a8.aygun.me/a8/emu . Zapisz poprzednie ustawienie, ustaw XL/XE, 64K, PAL, GTIA i Reboot to apply. Menu → Boot image… → wybierz świeżo zbudowany plik po ścieżce, unikaj mylących wpisów walker w Recents. Przetestuj ATR i XEX niezależnie. Sprawdź start, Z, X, SPACE, celowanie, reakcję wrogów, drogę i punkty. Lewy Shift jest przypisany do triggera, strzałki do joysticka. Obejrzyj zrzuty. Przywróć poprzednią konfigurację. Wskaźnik strony mierzy emulator, nie FPS gry. Jeśli nie masz dostępu do przeglądarki, zgłoś ten brak uczciwie. Nie podszywaj się pod użytkownika ani nie publikuj binariów w sieci.

## 7. Przekazanie

Po każdej stabilnej iteracji uaktualnij VERSION, README.md, CHANGELOG.md, docs/STAN_PROJEKTU.md, docs/GR8.md. Zapisz releases/<wersja>/walker.atr, walker.xex, ZIP źródeł, testów i wyników, zrzuty i sumy SHA-256. Nie pakuj rekurencyjnie archiwów, narzędzi VM ani prywatnych danych. W docs/HANDOFF.md opisz wersję, zmiany, dokładnie uruchomione testy, usterki oraz najbliższy krok. Wyniki podawaj po polsku ze ścieżkami do plików i prawdziwymi zrzutami. Nigdy nie twierdź, że uruchomiłeś coś, czego nie sprawdziłeś. Test 198 wymuszonych klatek kampanii nie jest pełnym przejściem przez człowieka.

Zacznij teraz od sprawdzenia plików i pierwszej małej poprawki. Nie poprzestawaj na planie.

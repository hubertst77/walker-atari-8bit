# Walker — Atari 8-bit Port (.atr / .xex)

Natywny port gry **Walker** (prototyp HTML5/JS `walker_itch_v7`) na **Atari 8-bit 64 KB (800XL / 65XE), PAL** w **Mad-Pascal + MADS**, jako bootowalny obraz **`.atr` DS/DD 360 KB** oraz `.xex`.

Wersja: zob. [VERSION](VERSION) · historia: [CHANGELOG.md](CHANGELOG.md)

**Status:** Etap 1 BERLIN 1944 grywalny (fale, czołg, helikopter, miny, skrzynki, pociąg pancerny → `STAGE 1 CLEAR`). Etapy 2–4 w planach.

## Sterowanie
Z/X — chód · SPACE — strzał · strzałki / IJKL — celowanie · joystick port 1 · RETURN — restart

## Szybki start
```bash
sudo apt-get install -y fpc atari800 xvfb scrot xdotool python3-pil
make build   # MADS + Mad-Pascal -> build/walker.xex, build/walker.atr
make test    # smoke + atari800 pod Xvfb (zrzuty w build/*.png)
make run     # interaktywnie w atari800
```
Gotowe binarki z CI: gałąź [`ci-artifacts`](https://github.com/hubertst77/walker-atari-8bit/tree/ci-artifacts). Test w przeglądarce: https://a8.aygun.me/a8/emu

## Dokumentacja
- [STAN_PROJEKTU.md](docs/STAN_PROJEKTU.md) — aktualny stan, TODO, pułapki
- [ARCHITEKTURA_ATARI8BIT.md](docs/ARCHITEKTURA_ATARI8BIT.md) — Display List, DLI, PMG, mapa pamięci (§4.0 = faktyczna)
- [ANALIZA_TECHNICZNA.md](docs/ANALIZA_TECHNICZNA.md), [PLAN_DZIALANIA.md](docs/PLAN_DZIALANIA.md) — analiza i plan pierwotny
- [MANUAL_TESTS.md](tests/MANUAL_TESTS.md) — scenariusze testów ręcznych
- [CONTINUATION_PROMPT_CHATGPT.md](docs/CONTINUATION_PROMPT_CHATGPT.md) — prompt do kontynuacji w innym asystencie

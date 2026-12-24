# Walker — Atari 8-bit Port (.atr)

Natywny port gry **Walker** (na bazie HTML5/JS prototypu `walker_itch_v7`) na komputery **Atari 8-bit (800XL / 65XE / 130XE)** w **Mad-Pascal + MADS**, pakowany jako bootowalny obraz dyskietki **`.atr` (DS/DD 360 KB)**.

## Dokumentacja
- [ANALIZA_TECHNICZNA.md](docs/ANALIZA_TECHNICZNA.md) — pełna analiza kodu, zasobów PNG i budżetu 2bpp/POKEY
- [ARCHITEKTURA_ATARI8BIT.md](docs/ARCHITEKTURA_ATARI8BIT.md) — Display List (ANTIC Mode E), DLI, PMG, mapa RAM 64 KB i format `.atr`
- [PLAN_DZIALANIA.md](docs/PLAN_DZIALANIA.md) — plan realizacji w 6 fazach

## Szybki start
```bash
make assets   # konwersja PNG -> 2bpp (zones, sprites, bosses, tables.inc)
make xex      # kompilacja Mad-Pascal + MADS
make atr      # budowa walker.atr (DS/DD 360 KB)
make run      # uruchomienie w atari800
```

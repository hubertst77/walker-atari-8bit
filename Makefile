PYTHON  := python3
MP      := mp
MADS    := mads
EMU     := atari800

SRC     := src/walker.pas
XEX     := build/walker.xex
ATR     := build/walker.atr
LAYOUT  := dsdd

.PHONY: all assets xex atr run clean

all: assets atr

assets:
	$(PYTHON) tools/convert_zones.py
	$(PYTHON) tools/convert_sprites.py
	$(PYTHON) tools/convert_bosses.py
	$(PYTHON) tools/export_tables.py

xex: $(XEX)

$(XEX): $(SRC) src/generated/tables.inc
	@mkdir -p build
	$(MP) $(SRC) -o:build/walker.a65
	$(MADS) build/walker.a65 -x -i:$(MP_LIB) -o:$(XEX)

atr: assets
	$(PYTHON) tools/make_atr.py --layout $(LAYOUT) $(if $(wildcard $(XEX)),--xex $(XEX),) --out $(ATR)

run: atr
	$(EMU) -xl -pal $(ATR)

clean:
	rm -rf build/walker.a65 build/walker.xex build/walker.atr

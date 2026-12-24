PYTHON  := python3

.PHONY: all build assets test smoke emu run clean

all: build test

# Regenerate asset includes from ../walker_src art (only needed when art changes)
assets:
	$(PYTHON) tools/convert_zones.py
	$(PYTHON) tools/convert_sprites.py
	$(PYTHON) tools/convert_bosses.py
	$(PYTHON) tools/export_tables.py
	$(PYTHON) tools/export_stage1_inc.py

# MADS + Mad-Pascal -> build/walker.xex, build/walker.atr (same as CI)
build:
	bash scripts/build_local.sh

smoke:
	bash tests/test_smoke_ci.sh

emu:
	bash scripts/test_emu_local.sh

test: smoke emu

run: build
	atari800 -xl -pal build/walker.atr

clean:
	rm -f build/walker.a65 build/walker.xex build/walker.atr build/bootloader.bin build/*.png build/*.log

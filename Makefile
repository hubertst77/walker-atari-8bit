PYTHON  := python3

.PHONY: all build assets test smoke emu emu-regression emu-controls run clean

all: build test

# Regenerate native GR.8 sprites and both Berlin strips.
assets:
	$(PYTHON) tools/gr15.py

# MADS + Mad-Pascal -> build/walker.xex, build/walker.atr (same as CI)
build:
	bash scripts/build_local.sh

smoke:
	bash tests/test_smoke_ci.sh

emu:
	bash scripts/test_emu_local.sh

emu-regression:
	$(PYTHON) tests/test_emu_renderer.py
	$(PYTHON) tests/test_emu_restore.py
	$(PYTHON) tests/test_emu_blit.py
	$(PYTHON) tests/test_emu_gun.py
	$(PYTHON) tests/test_emu_sniper.py
	$(PYTHON) tests/test_emu_shots.py
	$(PYTHON) tests/test_emu_wave_limit.py
	$(PYTHON) tests/test_emu_walk_limit.py
	$(PYTHON) tests/test_emu_gun_walk.py
	$(PYTHON) tests/test_emu_multihit.py
	$(PYTHON) tests/test_emu_game_over.py
	$(PYTHON) tests/test_emu_machines.py
	$(PYTHON) tests/test_emu_playthrough.py
	$(PYTHON) tests/test_emu_combat.py
	$(PYTHON) tests/test_emu_campaign.py
	$(PYTHON) tests/test_emu_zones.py

emu-controls:
	$(PYTHON) tests/test_emu_controls.py

test: smoke emu

run: build
	atari800 -xl -pal build/walker.atr

clean:
	rm -f build/walker.a65 build/walker.lst build/walker.xex build/walker.atr build/bootloader.bin build/*.png build/*.log

.PHONY: emu-pmg
emu-pmg: emu
	$(PYTHON) tests/test_emu_pmg.py

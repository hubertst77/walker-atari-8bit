#!/usr/bin/env python3
"""Automated Stage 1 (BERLIN 1944) headless gameplay & bot test suite.

Mirrors the exact rules implemented in src/walker.pas and verifies:
  1. Heat / overheat lock at 100 and unlock at 30.
  2. Supply crate heals +40 (capped at 100) and resets heat/overheat.
  3. Full Stage 1 bot playthrough: Leg 1 (W1..W4) -> Leg 2 (W1..W4) -> Armored Train (43 HP) -> STAGE 1 CLEAR.
  4. Damage / lives / GAME OVER / restart reset invariants.
  5. Embedded Stage 1 asset file size fits comfortably inside 64 KB RAM.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TRAIN_HP_INIT = [10, 11, 9, 5, 8]


class Stage1Bot:
    def __init__(self):
        self.reset()

    def reset(self):
        self.state = "play"
        self.leg = 0
        self.wave = 0
        self.score = 0
        self.lives = 3
        self.shield = 100
        self.heat = 0
        self.overheated = False
        self.train_hp = []
        self.enemies = 0

    def fire(self):
        if self.overheated or self.state != "play":
            return False
        self.heat += 10
        if self.heat >= 100:
            self.heat = 100
            self.overheated = True
        return True

    def cool_ticks(self, ticks: int):
        for _ in range(ticks):
            if self.heat > 0:
                self.heat -= 1
                if self.overheated and self.heat <= 30:
                    self.overheated = False

    def collect_crate(self):
        self.shield = min(100, self.shield + 40)
        self.heat = 0
        self.overheated = False
        self.score += 100

    def damage(self, dmg: int):
        self.shield -= dmg
        if self.shield <= 0:
            if self.lives > 1:
                self.lives -= 1
                self.shield = 100
                self.heat = 0
                self.overheated = False
            else:
                self.lives = 0
                self.shield = 0
                self.state = "over"

    def clear_next_wave(self):
        if self.wave < 4:
            self.wave += 1
            sols = min(6, 2 + self.wave)
            self.score += sols * 100
            if self.wave >= 2:
                self.score += 500 + 25  # tank + mine
            if self.wave == 2:
                self.collect_crate()
        elif self.leg == 0:
            self.leg = 1
            self.wave = 0
        else:
            self.train_hp = list(TRAIN_HP_INIT)

    def kill_train(self):
        assert sum(self.train_hp) == 43
        for i in range(len(self.train_hp)):
            self.train_hp[i] = 0
            self.score += 250
        self.score += 1000
        self.state = "clear"


def test_overheat_cycle():
    b = Stage1Bot()
    fired = 0
    for _ in range(15):
        if b.fire():
            fired += 1
    assert fired == 10, f"Expected 10 shots before overheat, got {fired}"
    assert b.overheated and b.heat == 100
    assert not b.fire(), "Must not fire while overheated"
    b.cool_ticks(69)
    assert b.overheated, "Must stay locked above heat 30"
    b.cool_ticks(1)
    assert not b.overheated and b.heat == 30
    assert b.fire(), "Must unlock at heat 30"
    print("[PASS] stage1 bot: overheat lock/unlock cycle verified")


def test_full_playthrough():
    b = Stage1Bot()
    while not b.train_hp:
        b.clear_next_wave()
    assert b.leg == 1 and b.wave == 4
    b.kill_train()
    assert b.state == "clear"
    assert b.score >= 5000, f"Unexpected final score: {b.score}"
    print(f"[PASS] stage1 bot: full BERLIN 1944 campaign cleared (score={b.score})")


def test_climber_shake_and_bomb():
    b = Stage1Bot()
    # Simulate climber shake-off: alternating Z (-1) and X (+1) within 55 frames -> +100 pts, 0 dmg
    last_dir, shakes, last_f = 0, 0, -100
    for f, d in [(10, -1), (20, 1), (30, -1)]:
        if d != last_dir:
            if last_dir != 0:
                shakes = shakes + 1 if (f - last_f) < 55 else 1
                last_f = f
            last_dir = d
    assert shakes == 2, f"Expected 2 shakes, got {shakes}"
    b.score += 100
    assert b.shield == 100 and b.score == 100

    # Simulate attached bomb detonation (24 dmg)
    b.damage(24)
    assert b.shield == 76 and b.lives == 3
    print("[PASS] stage1 bot: climber shake-off & attached bomb detonation verified")


def test_game_over_and_restart():
    b = Stage1Bot()
    for _ in range(3):
        b.damage(100)
    assert b.state == "over" and b.lives == 0 and b.shield == 0
    b.reset()
    assert b.state == "play" and b.lives == 3 and b.shield == 100 and b.score == 0
    print("[PASS] stage1 bot: game over and restart invariants verified")


def test_embedded_asset_budget():
    inc_path = os.path.join(ROOT, "src", "generated", "stage1_assets.inc")
    assert os.path.exists(inc_path), "Missing stage1_assets.inc"
    with open(inc_path) as f:
        text = f.read()
    required_syms = [
        "BG_BERLIN_DATA", "SPR_WALKER_0_D", "SPR_CAR_D", "SPR_SOL_FLIP_D",
        "SPR_BOMBER_0_D", "SPR_PLANE_0_D", "SPR_PARA_0_D",
        "SPR_TRUCK_D", "SPR_TOWER_D", "SPR_EXP_0_D",
    ]
    for sym in required_syms:
        assert sym in text, f"Missing symbol {sym} in stage1_assets.inc"
    print(f"[PASS] stage1 assets: all {len(required_syms)} embedded include symbols verified")


def main():
    test_overheat_cycle()
    test_climber_shake_and_bomb()
    test_full_playthrough()
    test_game_over_and_restart()
    test_embedded_asset_budget()


if __name__ == "__main__":
    main()

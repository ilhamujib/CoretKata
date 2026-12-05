# Coret Kata — Jurus Ejaan SD!

An educational arcade slicing game built with **Godot 4** (Compatibility / WebGL2 renderer) designed to help Indonesian elementary school students (**Kelas 3, 4, dan 5 SD**) master standard Indonesian spelling (**Kata Baku vs. Kata Tidak Baku** per **KBBI**).

Styled after an Indonesian school lined notebook (*buku tulis sekolah SD*), players swipe with a teacher's red correction pen to tear **non-standard words** (e.g., `APOTIK` → `APOTEK`, `PRAKTEK` → `PRAKTIK`) while letting **standard words** fall safely untouched. At the end of each round, a sticky-note summary displays a deduplicated **Catatan Koreksi** (correction review list) so mistakes become immediate learning moments.

---

## Gameplay & Educational Highlights

- **120 Curated KBBI Word Entries (`features/words/words_sd.json`):** Perfectly balanced (60 standard / 60 non-standard) across **Kelas 3**, **Kelas 4**, and **Kelas 5 SD**, playable per grade or combined (`Semua (3-5)` default).
- **Child-Friendly Physics & Controls:**
  - *Apex hang-time* slows cards near the top of their parabolic arc and locks text tilt within `±5°` for effortless reading.
  - Anti-scribble swipe cap (`0.4s` max per stroke) encourages deliberate red-pen strokes and enables multi-slice combos within a single swipe.
  - Works seamlessly across desktop mouse, touchscreens, and mobile web via `emulate_mouse_from_touch = true`.
- **Dynamic Paper-Tearing VFX:** Real-time `Polygon2D` zigzag clipping (`CLIP_CHILDREN_ONLY`) splits index-card sprites and text cleanly along the player's exact swipe vector, paired with torn paper confetti and green/red teacher rubber stamps.

---

## Technical Architecture

Built strictly against [`ARCHITECTURE.md`](ARCHITECTURE.md) with zero shortcuts:

- **Context-Based Architecture (0 Gameplay Autoloads):** A persistent `RootContext` owns `SharedServices` (`AudioService`, `SaveService`, `WordRepository`) and `GameState`, swapping `MainMenuContext` and `GameplayContext` inside `ContextContainer` without `change_scene_to_file()`.
- **Deterministic 3-Stage Dependency Injection:** Every context and controller follows `build_services()` → `bind_services(...)` → `setup()`, keeping dependency passing shallow (`≤ 3` levels) and preventing hidden `_ready()` race conditions.
- **Feature Encapsulation & Acyclic Layers:** Organized by feature (`shared/`, `features/` Layers 0–2, `tests/`). Presentational UI views (`features/ui/`) never reference services or mutate `GameState`; all communication follows *Call Down, Signal Up* without any global EventBus.
- **Strict Static Typing (0 Warnings):** All 5 strict GDScript warnings (`untyped_declaration`, `inferred_declaration`, `unsafe_property_access`, `unsafe_cast`, `unsafe_call_argument`) are enabled. Zero `$NodePath`, `get_node()`, or `get_parent()` calls; all scripts remain modular (`≤ 148` lines).
- **Composition over Inheritance:** `CardVisual.tscn` is reused cleanly by both `WordCard.tscn` and `SlicedHalf.tscn`, and every entity/UI scene is self-contained for standalone **F6** inspection.
- **Pure Static Geometry (`SliceMath`):** Angle-independent zigzag seam generation and clockwise polygon splitting verified by automated unit tests across cardinal, diagonal, and edge-case vectors.

---

## Project Structure

```text
res://
├── ARCHITECTURE.md               # Mandatory technical contract
├── export_presets.cfg            # Ready-to-use Web HTML5 preset (single-threaded)
├── project.godot                 # 720x1280 Portrait, gl_compatibility, strict typing
├── shared/                       # Cross-feature notebook theme, paper bg, tape button, fonts
├── features/
│   ├── audio/                    # [Layer 0] Pooled AudioService & procedural school SFX
│   ├── save/                     # [Layer 0] Local high score & mute persistence
│   ├── words/                    # [Layer 0] words_sd.json, WordEntry, WordRepository
│   ├── state/                    # [Layer 0] Pure GameState model
│   ├── slicing/                  # [Layer 1] SliceMath, BladeTrail, CardVisual, SlicedHalf, WordCard
│   ├── gameplay_systems/         # [Layer 1] ScoreController, SessionController, WordSpawner, EffectsSpawner, CorrectionStamp
│   ├── ui/                       # [Layer 1] Pure presentational HUD, GameOverPanel, MainMenuView
│   └── contexts/                 # [Layer 2] RootContext (Main Scene), MainMenuContext, GameplayContext
└── tests/                        # Zero-dependency headless CLI test runner & 4 unit test suites
```

---

## Running & Testing

### Open & Play in Godot 4
1. Open the project in **Godot 4.7+** (or compatible Godot 4.x using the **Compatibility** renderer).
2. Press **F5** to launch `res://features/contexts/root/root_context.tscn`.
3. Any leaf scene (`card_visual.tscn`, `word_card.tscn`, `sliced_half.tscn`, `hud.tscn`, `game_over_panel.tscn`, `main_menu_view.tscn`) can also be previewed standalone with **F6**.

### Run Headless Unit Tests (CLI)
No external testing plugins are required. Run all 4 test suites (`TestSliceMath`, `TestWordRepository`, `TestScoreController`, `TestSessionController`) via CLI:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

Expected output: `[TEST SUMMARY] Passed: 19 | Failed: 0` (exit code `0`).

---

## Web HTML5 Export (itch.io / Vercel / Static Hosting)

The included [`export_presets.cfg`](export_presets.cfg) is pre-configured for hassle-free static hosting:
- **Renderer:** `gl_compatibility` (identical `Polygon2D` clipping & font rendering across Web and Desktop).
- **Thread Support:** Disabled (`variant/thread_support = false`) so the build runs directly on **itch.io**, **Vercel**, **Netlify**, or **GitHub Pages** without requiring `Cross-Origin-Opener-Policy` / `Cross-Origin-Embedder-Policy` (COOP/COEP) headers.
- **Clean Packaging:** Excludes `addons/godot_ai/*` and `tests/*` from exported builds (and `mcp_export_plugin.gd` strips the dev-only `_mcp_game_helper` editor autoload automatically).

### Export Steps
1. Install the matching Godot 4 Web Export Templates (`Editor → Manage Export Templates`).
2. Export via **Project → Export → Web → Export Project** (output: `build/web/index.html`), or via CLI:

```bash
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
```

3. For **itch.io**, zip the contents of `build/web/` (ensuring `index.html` is at the archive root) and enable *This file will be played in the browser*. For **Vercel / Netlify**, deploy `build/web/` directly as a static directory.
# coret_kata

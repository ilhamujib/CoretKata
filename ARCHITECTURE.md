# ARCHITECTURE.md — Coret Kata (Godot 4)

Dokumen ini adalah kontrak arsitektur wajib untuk seluruh pengembangan **Coret Kata**, menyelaraskan prinsip arsitektur modular Godot (*Context-Based Architecture*, *Dependency Injection*, *Feature Encapsulation*, *State Segregation*) dengan **Godot Engine Official Best Practices**. Setiap kode, scene, dan aset yang dibuat harus mematuhi aturan di bawah ini agar *loosely coupled*, mudah dibaca, dan dapat diuji secara terisolasi.

## 1. Konfigurasi Proyek & Standar GDScript

### 1.1 Target Platform & Viewport

* **Viewport:** `720 × 1280` (Portrait), Stretch Mode `canvas_items`, Aspect `keep`.

* **Renderer:** `Compatibility` (wajib agar *polygon clipping* dan font identik pada ekspor HTML5 Web dan Android).

* **Input:** Aktifkan `input_devices/pointing/emulate_mouse_from_touch = true`.

### 1.2 Strict Static Typing (Wajib)

Aktifkan seluruh peringatan berikut di `Project Settings -> Debug -> GDScript` (mode Advanced):

* `untyped_declaration`: **Warning** (atau **Error**)

* `inferred_declaration`: **Warning**

* `unsafe_property_access`: **Warning**

* `unsafe_cast`: **Warning**

* `unsafe_call_argument`: **Warning**

Aturan penulisan tipe:

* Semua variabel, parameter fungsi, dan *return type* wajib bertipe eksplisit (termasuk `-> void`).

* Gunakan Typed Array (`Array[WordEntry]`) dan metode `.assign()` saat mengonversi array *untyped* (misalnya hasil parsing JSON).

* **Dilarang memakai operator `$NodePath`** atau `get_node("../...")` karena menghasilkan tipe generik `Node` dan rapuh terhadap perubahan hierarki. Gunakan `@export var` bertipe spesifik (untuk *child node* maupun `PackedScene`) dan pasangkan di Inspector.

### 1.3 Konvensi Penamaan & Urutan Kode (Godot Style Guide)

* **Folder & File:** `snake_case` (`word_card.tscn`, `word_card.gd`, `slice_math.gd`).

* **Nama Node & `class_name`:** `PascalCase` (`WordCard`, `GameplayContext`).

* **Urutan Deklarasi dalam Skrip `.gd`:**

   1. `@tool` (jika ada)

   2. `class_name`

   3. `extends`

   4. Docstring (`## ...`)

   5. `signal`

   6. `enum` & `const`

   7. `@export` variables

   8. Public variables & Private variables (`_var_name`)

   9. Built-in virtual methods (`_init`, `_enter_tree`, `_ready`, `_process`, `_input`)

  10. Dependency Injection lifecycle (`build_services`, `bind_services`, `setup`)

  11. Public methods & Private methods (`_method_name`)

## 2. Arsitektur Hierarki Berbasis Konteks (*Context-Based Architecture*)

**Dilarang menggunakan Global Autoload Singletons** (termasuk `GameManager` atau `EventBus` global). Seluruh alur hidup layanan dikelola secara eksplisit oleh hierarki **Context** di dalam `SceneTree`:

```
RootContext (Main Scene — tidak pernah di-unload)
├── SharedServices
│   ├── AudioService          (BGM & SFX lintas-konteks)
│   ├── SaveService           (baca/tulis skor tertinggi lokal)
│   └── WordRepository        (loader words_sd.json)
├── GameStateHolder           (menampung instance GameState jangka panjang)
└── ContextContainer          (tempat swap aktif: hanya 1 Context dalam satu waktu)
    ├── MainMenuContext       (saat di Menu Utama)
    └── GameplayContext       (saat sesi bermain & evaluasi Game Over)

```

### Aturan Context

* **Konteks adalah mode dengan aturan berbeda:** `MainMenuContext` dan `GameplayContext` adalah dua konteks terpisah. Pilihan tingkat kelas (Kelas 3, 4, 5 SD) **bukan** konteks terpisah—semuanya berjalan di dalam `GameplayContext` dengan parameter filter data yang berbeda.

* **Transisi Scene Terpusat:** Dilarang memanggil `get_tree().change_scene_to_file()`. Seluruh pergantian konteks dilakukan oleh `RootContext` dengan cara membongkar (`queue_free()`) konteks lama di `ContextContainer`, menginstansiasi `PackedScene` konteks baru, lalu menjalankan siklus injeksi dependensi.

## 3. Dependency Injection & Siklus Inisialisasi 3 Tahap

Karena skrip turunan `Node` di Godot tidak mendukung konstruktor berparameter, seluruh dependensi disuntikkan dari atas ke bawah melalui **3 tahap deterministik** (tidak menyembunyikan inisialisasi lintas-node di `_ready()`):

1. **`build_services()`** — Context menginstansiasi layanan dan sub-scene miliknya lalu menambahkannya ke pohon (`add_child`). Belum boleh memanggil metode layanan lain.

2. **`bind_services(...)`** — Context menyuntikkan referensi bertipe eksplisit yang dibutuhkan setiap layanan/controller/UI (termasuk *shared service* dari `RootContext`).

3. **`setup()`** — Dijalankan hanya setelah semua dependensi dijamin terikat; aman untuk menghubungkan sinyal, memuat data awal, dan memulai state awal.

> **Batas Kedalaman:** Jika sebuah dependensi harus diteruskan lebih dari 3 tingkat ke bawah, hentikan dan evaluasi ulang batas fitur atau angkat aksinya melalui sinyal ke parent/context.

## 4. Pemilihan Tipe Objek & Pemisahan State (*Segregating Game State*)

Terapkan prinsip *Node Alternatives* dari Godot Best Practices: **jangan menjadikan semua kelas sebagai `Node`** jika tidak membutuhkan transformasi 2D atau siklus `SceneTree`.

* **`Resource` / `RefCounted` untuk Data Murni (State):**

  * `WordEntry (RefCounted)` — Menyimpan `raw_word: String`, `standard_word: String`, `is_standard: bool`, `grade_level: int`.

  * `GameState (RefCounted)` — Menyimpan seluruh state sesi & progres (`score: int`, `high_score: int`, `lives: int`, `selected_grade: int`, `mistake_log: Array[WordEntry]`, `flow_state: FlowState`). Hanya berisi data dan *getter* sederhana; **dilarang berisi logika mutasi kompleks atau referensi UI**.

* **Controller / Service (`Node` atau `RefCounted`) untuk Mutasi Logika:**

  * `ScoreController` — Menangani penambahan skor, kombo, dan sinkronisasi skor tertinggi via `SaveService`.

  * `SessionController` — Mengatur alur `READY -> PLAYING -> PAUSED -> GAME_OVER`, pengurangan nyawa, dan pencatatan `mistake_log`.

  * `WordSpawner` — Mengatur interval gelombang, batas layar, dan vektor lemparan parabola.

* **Komposisi di atas Pewarisan (*Composition over Inheritance*):**

  * Bangun entitas dari komponen kecil yang mandiri. `CardVisual.tscn` hanya merender kertas dan teks; `WordCard.tscn` dan `SlicedHalf.tscn` keduanya memakai instance `CardVisual.tscn` tanpa pewarisan kelas berlapis.

  * Setiap scene komponen wajib **self-contained** (dapat dijalankan terpisah dengan F6 untuk pengujian visual tanpa crash).

## 5. Komunikasi: *Call Down, Signal Up* (Tanpa Global Signal Hub)

**Dilarang membuat satu file pusat sinyal (`EventBus.gd` / `Signals.gd`) yang menyimpan seluruh sinyal game.**

* **Call Down:** Parent / Context memanggil metode langsung pada child atau controller yang dimilikinya.

* **Signal Up:** Child tidak pernah mengetahui siapa parent-nya; child hanya mendeklarasikan dan memancarkan sinyal miliknya sendiri. Parent/Context bertugas menghubungkan sinyal tersebut ke layanan lain (misal memicu `AudioService.play_sfx()`).

| Pemilik Sinyal (Class) | Nama Sinyal & Parameter Bertipe | Pendengar (Context / Parent) | 
| ----- | ----- | ----- | 
| `MainMenuContext` | `start_requested(grade_level: int)` | `RootContext` | 
| `GameplayContext` | `return_to_menu_requested()` | `RootContext` | 
| `WordCard` | `sliced(entry: WordEntry, pos: Vector2, swipe_dir: Vector2)` | `GameplayContext` / `SessionController` | 
| `WordCard` | `missed_offscreen(entry: WordEntry)` | `SessionController` | 
| `BladeTrail` | `slice_hit(target: Node2D, swipe_dir: Vector2)` | `GameplayContext` | 
| `SessionController` | `lives_changed(new_lives: int)`, `game_over(final_state: GameState)` | `GameplayContext` -> `HUD` & `GameOverPanel` | 
| `ScoreController` | `score_changed(new_score: int, combo: int)` | `GameplayContext` -> `HUD` | 
| `GameOverPanel` | `replay_pressed()`, `main_menu_pressed()` | `GameplayContext` | 

## 6. Struktur Folder Berbasis Fitur (*Feature Encapsulation*)

Organisasi folder mengikuti batas fitur, **bukan tipe file**. Aset sprite, audio, scene (`.tscn`), dan skrip (`.gd`) yang hanya dipakai oleh satu fitur diletakkan di folder fitur yang sama.

```
res://
├── project.godot
├── ARCHITECTURE.md
├── shared/                           # Aset lintas-fitur (font, tema buku tulis, tombol washi tape)
│   ├── theme/
│   │   ├── notebook_theme.tres
│   │   ├── bg_notebook_page.png
│   │   └── btn_tape.png
│   └── fonts/
│       ├── andika_bold.ttf
│       └── patrick_hand.ttf
├── features/
│   ├── audio/                        # [Layer 0: Zero external feature dependency]
│   │   ├── audio_service.tscn
│   │   ├── audio_service.gd
│   │   └── sfx/ (sfx_pen_swipe.wav, sfx_paper_tear.wav, ...)
│   ├── save/                         # [Layer 0: Zero external feature dependency]
│   │   └── save_service.gd
│   ├── words/                        # [Layer 0: Data & Repository]
│   │   ├── words_sd.json
│   │   ├── word_entry.gd
│   │   └── word_repository.gd
│   ├── state/                        # [Layer 0: Pure State Model]
│   │   └── game_state.gd
│   ├── slicing/                      # [Layer 1: Leaf Gameplay Mechanic]
│   │   ├── slice_math.gd             # Pure static class (poligon zigzag & arah potongan)
│   │   ├── blade_trail.tscn
│   │   ├── blade_trail.gd
│   │   ├── card_visual.tscn
│   │   ├── card_visual.gd
│   │   ├── sliced_half.tscn
│   │   ├── sliced_half.gd
│   │   ├── word_card.tscn
│   │   ├── word_card.gd
│   │   └── assets/ (word_card_whole.png, slice_trail.png, particle_scrap.png)
│   ├── gameplay_systems/             # [Layer 1: Controllers & Spawner]
│   │   ├── score_controller.gd
│   │   ├── session_controller.gd
│   │   ├── word_spawner.tscn
│   │   ├── word_spawner.gd
│   │   └── correction_stamp.tscn     # Pop-up stempel hijau & tanda silang merah
│   ├── ui/                           # [Layer 1: Presentational UI Views]
│   │   ├── hud/ (hud.tscn, hud.gd, icon_heart_*.png)
│   │   ├── game_over/ (game_over_panel.tscn, game_over_panel.gd, panel_sticky_note.png)
│   │   └── main_menu/ (main_menu_view.tscn, main_menu_view.gd)
│   └── contexts/                     # [Layer 2: Orchestration Layer — tidak boleh di-depend fitur lain]
│       ├── root/
│       │   ├── root_context.tscn     # Main Scene
│       │   └── root_context.gd
│       ├── main_menu/
│       │   ├── main_menu_context.tscn
│       │   └── main_menu_context.gd
│       └── gameplay/
│           ├── gameplay_context.tscn
│           └── gameplay_context.gd
└── tests/                            # Automated Unit Tests (GDUnit4)
    ├── test_slice_math.gd
    ├── test_word_repository.gd
    ├── test_score_controller.gd
    └── test_session_controller.gd

```

### Aturan Arah Dependensi (Anti-Circular Dependency)

* **Layer 0** tidak boleh bergantung pada fitur mana pun di proyek ini.

* **Layer 1** hanya boleh bergantung pada **Layer 0** atau `shared/`. Jika fitur Layer 1 perlu memicu efek lintas-fitur (misal memutar SFX saat kertas terpotong), pancarkan sinyal agar **Layer 2** yang memanggil `AudioService`.

* **Layer 2 (`contexts/`)** adalah satu-satunya tempat orkestrasi seluruh fitur. Tidak boleh ada skrip di Layer 0 atau Layer 1 yang mengimpor atau mereferensikan skrip di `contexts/`.

## 7. Strategi Pengujian Terisolasi (*Automated Unit Testing*)

Gunakan add-on **GDUnit4** (atau GUT) secara terfokus pada logika inti yang berdampak tinggi—tidak perlu menguji *game feel* atau animasi visual:

1. **Prioritas 1 — Pure Static Utilities (`tests/test_slice_math.gd`):**

   * Uji pembuatan titik zigzag dan pemecahan poligon kiri/kanan agar selalu menghasilkan poligon valid (tidak kosong, urutan titik konsisten, dan mengikuti arah `swipe_dir`).

2. **Prioritas 2 — Data & Repository (`tests/test_word_repository.gd`):**

   * Uji parsing `words_sd.json`, filter tingkat kelas, dan jaminan pengacak tidak memunculkan kata yang sama berturut-turut.

3. **Prioritas 3 — Controllers dengan Mock Dependency (`tests/test_score_controller.gd`, `tests/test_session_controller.gd`):**

   * Uji aturan inti: memotong kata tidak baku menambah skor & kombo; memotong kata baku mengurangi nyawa dan mencatat ke `mistake_log`; nyawa mencapai `0` memancarkan sinyal `game_over`.

## 8. Batasan Pragmatis & Checklist Audit Antigravity

Prinsip arsitektur bertujuan mempercepat pengembangan dan memudahkan perawatan—**hindari *over-refactoring* yang menghambat rilis**. Di setiap akhir fase pengerjaan, jalankan checklist audit berikut:

* \[ \] Nol warning GDScript (*untyped declaration*, *unsafe access/cast/call*) di panel Output.

* \[ \] Nol Global Autoload di `Project Settings -> Autoload`.

* \[ \] Nol pemanggilan `get_parent()`, `$NodePath`, atau `change_scene_to_file()`.

* \[ \] Nol ketergantungan melingkar (*circular dependency*) antar folder di `features/`.

* \[ \] Seluruh skrip memiliki tanggung jawab tunggal dan ukuran terjaga (\~150 baris per file).

* \[ \] Seluruh scene entitas & UI dapat dibuka/diuji mandiri tanpa error *null reference*.

* \[ \] Seluruh test di `tests/` lulus dan ekspor HTML5 Web merender potongan `Polygon2D` secara identik dengan desktop.
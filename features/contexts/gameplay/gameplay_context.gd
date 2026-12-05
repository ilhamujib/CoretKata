class_name GameplayContext
extends Node
## Layer 2 orchestration context coordinating slicing, scoring, session flow, VFX, and HUD/GameOver UI.

signal return_to_menu_requested()

const TRANSITION_POP_DELAY: float = 0.11

@export var cards_container: Node2D
@export var effects_spawner: EffectsSpawner
@export var word_spawner: WordSpawner
@export var blade_trail: BladeTrail
@export var hud: HUD
@export var game_over_panel: GameOverPanel

var _audio_service: AudioService
var _save_service: SaveService
var _word_repository: WordRepository
var _game_state: GameState
var _score_controller: ScoreController
var _session_controller: SessionController
var _is_externally_bound: bool = false
var _signals_connected: bool = false
var _is_transitioning: bool = false

func _ready() -> void:
	call_deferred("_fallback_standalone_setup")

func build_services() -> void:
	_score_controller = ScoreController.new()
	_session_controller = SessionController.new()

func bind_services(audio: AudioService, save: SaveService, repo: WordRepository, state: GameState) -> void:
	_is_externally_bound = true
	_audio_service = audio
	_save_service = save
	_word_repository = repo
	_game_state = state
	_score_controller.bind_services(_game_state, _save_service)
	_session_controller.bind_services(_game_state)
	word_spawner.bind_services(_word_repository, cards_container)

func setup() -> void:
	_connect_signals()
	_start_new_session()

func _start_new_session() -> void:
	_is_transitioning = false
	var grade: int = _game_state.get_selected_grade()
	var muted: bool = _audio_service.is_muted() if _audio_service != null else false
	effects_spawner.setup()
	game_over_panel.setup()
	hud.setup(grade, SessionController.MAX_LIVES, muted)
	_score_controller.setup()
	_session_controller.setup()
	blade_trail.set_active(true)
	word_spawner.setup(grade)
	word_spawner.start_spawning()

func _connect_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	_score_controller.score_changed.connect(hud.update_score)
	_session_controller.lives_changed.connect(hud.update_lives)
	_session_controller.flow_state_changed.connect(_on_flow_state_changed)
	_session_controller.game_over.connect(_on_game_over)
	blade_trail.slice_hit.connect(_on_blade_slice_hit)
	blade_trail.swipe_ended.connect(_score_controller.end_swipe)
	word_spawner.card_spawned.connect(_on_card_spawned)
	hud.mute_pressed.connect(_on_mute_pressed)
	hud.pause_pressed.connect(func() -> void: _play_sfx(AudioService.SfxId.BUTTON_TAP); _session_controller.toggle_pause())
	hud.resume_pressed.connect(func() -> void: _play_sfx(AudioService.SfxId.BUTTON_TAP); _session_controller.resume_game())
	hud.main_menu_pressed.connect(_on_return_to_menu)
	game_over_panel.replay_pressed.connect(_on_replay_pressed)
	game_over_panel.main_menu_pressed.connect(_on_return_to_menu)

func _on_blade_slice_hit(target: Node2D, hit_pos: Vector2, swipe_dir: Vector2) -> void:
	if target is WordCard:
		var card: WordCard = target
		card.slice(hit_pos, swipe_dir)

func _on_card_spawned(card: WordCard) -> void:
	card.sliced.connect(_on_card_sliced)
	card.missed_offscreen.connect(_on_card_missed)
	_play_sfx(AudioService.SfxId.CARD_TOSS)

func _on_card_sliced(entry: WordEntry, card_pos: Vector2, local_hit: Vector2, swipe_dir: Vector2) -> void:
	var is_correct: bool = _session_controller.evaluate_slice(entry)
	effects_spawner.play_slice_feedback(entry, card_pos, local_hit, swipe_dir, is_correct)
	_play_sfx(AudioService.SfxId.PAPER_TEAR)
	if is_correct:
		_score_controller.register_correct_slice()
		word_spawner.update_difficulty(_game_state.get_score())
		_play_sfx(AudioService.SfxId.STAMP_CORRECT)
	else:
		_score_controller.reset_combo()
		_play_sfx(AudioService.SfxId.WRONG_BUZZ)

func _on_card_missed(entry: WordEntry) -> void:
	if not _session_controller.evaluate_missed(entry):
		_score_controller.reset_combo()
		effects_spawner.trigger_screen_shake(8.0, 0.18)
		_play_sfx(AudioService.SfxId.WRONG_BUZZ)

func _on_flow_state_changed(new_state: GameState.FlowState) -> void:
	var playing: bool = new_state == GameState.FlowState.PLAYING
	word_spawner.set_paused(not playing)
	blade_trail.set_active(playing)
	hud.set_pause_overlay_visible(new_state == GameState.FlowState.PAUSED)

func _on_game_over(final_state: GameState) -> void:
	word_spawner.stop_spawning()
	word_spawner.clear_cards()
	blade_trail.set_active(false)
	game_over_panel.show_results(final_state)
	_play_sfx(AudioService.SfxId.GAME_OVER)

func _on_mute_pressed() -> void:
	if _audio_service == null:
		return
	var muted: bool = _audio_service.toggle_muted()
	if _save_service != null:
		_save_service.save_muted(muted)
	hud.update_muted(muted)
	if not muted:
		_play_sfx(AudioService.SfxId.BUTTON_TAP)

func _on_replay_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_play_tap_and_wait(_start_new_session)

func _on_return_to_menu() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	word_spawner.stop_spawning()
	_play_tap_and_wait(func() -> void: return_to_menu_requested.emit())

func _play_tap_and_wait(action: Callable) -> void:
	_play_sfx(AudioService.SfxId.BUTTON_TAP)
	if is_inside_tree():
		await get_tree().create_timer(TRANSITION_POP_DELAY).timeout
	if is_inside_tree():
		action.call()

func _play_sfx(sfx_id: AudioService.SfxId) -> void:
	if _audio_service != null:
		_audio_service.play_sfx(sfx_id)

func _fallback_standalone_setup() -> void:
	if not _is_externally_bound:
		var repo: WordRepository = WordRepository.new()
		repo.setup()
		build_services()
		bind_services(null, SaveService.new(), repo, GameState.new())
		setup()

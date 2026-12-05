class_name WordSpawner
extends Node2D
## Spawns parabolic WordCards within safe 720px horizontal bounds with score-scaled cadence.

signal card_spawned(card: WordCard)

const EFFECTIVE_GRAVITY: float = 530.0
const FLIGHT_TIME_FACTOR: float = 3.2
const MAX_HORIZONTAL_SPEED: float = 45.0
const APEX_Y_MIN: float = 250.0
const APEX_Y_MAX: float = 440.0
const SCORE_FOR_MAX_SPEED: float = 500.0
const PAIR_START_SCORE: float = 100.0
const PAIR_MAX_CHANCE: float = 0.22

@export var spawn_timer: Timer
@export var word_card_scene: PackedScene
@export var base_spawn_interval: float = 2.45
@export var min_spawn_interval: float = 1.45
@export var viewport_width: float = 720.0
@export var spawn_y: float = 1365.0
@export var horizontal_margin: float = 228.0

var _word_repository: WordRepository
var _card_parent: Node2D
var _grade_level: int = WordRepository.GRADE_ALL
var _current_score: int = 0
var _is_running: bool = false
var _is_paused: bool = false
var _timer_connected: bool = false


func _ready() -> void:
	if spawn_timer != null and not _timer_connected:
		spawn_timer.timeout.connect(_on_spawn_timer_timeout)
		_timer_connected = true


func bind_services(word_repository: WordRepository, card_parent: Node2D) -> void:
	_word_repository = word_repository
	_card_parent = card_parent


func setup(grade_level: int) -> void:
	_grade_level = grade_level
	_current_score = 0
	_is_running = false
	_is_paused = false
	clear_cards()
	if spawn_timer != null:
		spawn_timer.stop()
		spawn_timer.wait_time = base_spawn_interval


func start_spawning() -> void:
	_is_running = true
	_is_paused = false
	if spawn_timer != null:
		spawn_timer.paused = false
		spawn_timer.wait_time = _compute_interval(_current_score)
		spawn_timer.start()
	_spawn_single_card(0.0, 0.0)


func stop_spawning() -> void:
	_is_running = false
	if spawn_timer != null:
		spawn_timer.stop()


func set_paused(paused: bool) -> void:
	_is_paused = paused
	if spawn_timer != null:
		spawn_timer.paused = paused
	if _card_parent == null:
		return
	for child: Node in _card_parent.get_children():
		if child is WordCard:
			var card: WordCard = child
			card.set_paused(paused)


func clear_cards() -> void:
	if _card_parent == null:
		return
	for child: Node in _card_parent.get_children():
		child.queue_free()


func update_difficulty(current_score: int) -> void:
	_current_score = maxi(0, current_score)
	if spawn_timer != null:
		spawn_timer.wait_time = _compute_interval(_current_score)


func _on_spawn_timer_timeout() -> void:
	if not _is_running or _is_paused:
		return
	var pair_chance: float = clampf((float(_current_score) - PAIR_START_SCORE) / 1800.0, 0.0, PAIR_MAX_CHANCE)
	if randf() < pair_chance:
		_spawn_single_card(-60.0, 0.0)
		_spawn_single_card(60.0, 160.0)
	else:
		_spawn_single_card(0.0, 0.0)


func _spawn_single_card(x_bias: float, y_extra_offset: float) -> void:
	if _word_repository == null or _card_parent == null or word_card_scene == null:
		return
	var entry: WordEntry = _word_repository.get_random_entry(_grade_level)
	if entry == null:
		return

	var instance: Node = word_card_scene.instantiate()
	if not (instance is WordCard):
		instance.queue_free()
		return
	var card: WordCard = instance

	var min_x: float = horizontal_margin
	var max_x: float = maxf(min_x, viewport_width - horizontal_margin)
	var x_start: float = clampf(randf_range(min_x, max_x) + x_bias, min_x, max_x)
	var x_end: float = clampf(randf_range(min_x, max_x) + x_bias * 0.5, min_x, max_x)
	var start_y: float = spawn_y + y_extra_offset
	var apex_y: float = randf_range(APEX_Y_MIN, APEX_Y_MAX)
	var rise_height: float = maxf(240.0, start_y - apex_y)

	var vy: float = -sqrt(2.0 * EFFECTIVE_GRAVITY * rise_height)
	var flight_time: float = maxf(2.4, (FLIGHT_TIME_FACTOR * absf(vy)) / EFFECTIVE_GRAVITY)
	var vx: float = clampf((x_end - x_start) / flight_time, -MAX_HORIZONTAL_SPEED, MAX_HORIZONTAL_SPEED)

	card.position = Vector2(x_start, start_y)
	_card_parent.add_child(card)
	card.setup(entry, Vector2(vx, vy), clampf(vx * 0.02, -4.0, 4.0))
	card_spawned.emit(card)


func _compute_interval(score: int) -> float:
	var t: float = clampf(float(score) / SCORE_FOR_MAX_SPEED, 0.0, 1.0)
	return lerpf(base_spawn_interval, min_spawn_interval, t)

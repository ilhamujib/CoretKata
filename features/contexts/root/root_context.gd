class_name RootContext
extends Node
## Main Scene root managing persistent SharedServices, GameState, and single-active Context swapping.

@export var shared_services_container: Node
@export var context_container: Node
@export var audio_service_scene: PackedScene
@export var main_menu_context_scene: PackedScene
@export var gameplay_context_scene: PackedScene
@export var words_json_path: String = WordRepository.DEFAULT_JSON_PATH

var _audio_service: AudioService
var _save_service: SaveService
var _word_repository: WordRepository
var _game_state: GameState
var _active_context: Node


func _ready() -> void:
	build_services()
	bind_services()
	setup()
	_transition_to_main_menu()


func build_services() -> void:
	_save_service = SaveService.new()
	_word_repository = WordRepository.new()
	_game_state = GameState.new()
	if audio_service_scene != null and shared_services_container != null:
		var inst: Node = audio_service_scene.instantiate()
		if inst is AudioService:
			_audio_service = inst
			shared_services_container.add_child(_audio_service)
		else:
			inst.queue_free()


func bind_services() -> void:
	_word_repository.bind_services(words_json_path)


func setup() -> void:
	_save_service.setup()
	_word_repository.setup()
	_game_state.high_score = _save_service.load_high_score()
	var saved_muted: bool = _save_service.load_muted()
	if _audio_service != null:
		_audio_service.setup(saved_muted)
		_audio_service.play_bgm()


func _transition_to_main_menu() -> void:
	if main_menu_context_scene == null or context_container == null:
		return
	_clear_active_context()
	var inst: Node = main_menu_context_scene.instantiate()
	if not (inst is MainMenuContext):
		inst.queue_free()
		return
	var menu_ctx: MainMenuContext = inst
	context_container.add_child(menu_ctx)
	menu_ctx.build_services()
	menu_ctx.bind_services(_audio_service, _save_service, _game_state)
	menu_ctx.setup()
	menu_ctx.start_requested.connect(_on_start_requested)
	_active_context = menu_ctx


func _transition_to_gameplay(grade_level: int) -> void:
	if gameplay_context_scene == null or context_container == null:
		return
	_clear_active_context()
	_game_state.selected_grade = grade_level
	var inst: Node = gameplay_context_scene.instantiate()
	if not (inst is GameplayContext):
		inst.queue_free()
		return
	var game_ctx: GameplayContext = inst
	context_container.add_child(game_ctx)
	game_ctx.build_services()
	game_ctx.bind_services(_audio_service, _save_service, _word_repository, _game_state)
	game_ctx.setup()
	game_ctx.return_to_menu_requested.connect(_on_return_to_menu_requested)
	_active_context = game_ctx


func _clear_active_context() -> void:
	if _active_context != null:
		if context_container != null and _active_context.is_inside_tree():
			context_container.remove_child(_active_context)
		_active_context.queue_free()
		_active_context = null


func _on_start_requested(grade_level: int) -> void:
	_transition_to_gameplay(grade_level)


func _on_return_to_menu_requested() -> void:
	_transition_to_menu_safe()


func _transition_to_menu_safe() -> void:
	_transition_to_main_menu()

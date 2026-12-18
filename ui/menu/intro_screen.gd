class_name IntroScreen
extends Control
## Yeni profilde oyun başlamadan önce bir kez oynayan açılış hikâyesi (`StoryScripts.intro`, oynatıcı `StoryScene`).
## Bitince ya da Esc ile geçilince "intro_seen" bayrağı yazılır, kayıt tutulur ve koşu sahnesine geçilir.

var scene: StoryScene = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	scene = StoryScene.new()
	scene.beats = StoryScripts.intro()
	add_child(scene)
	scene.finished.connect(_on_finished)


func _on_finished(_skipped: bool) -> void:
	Story.set_flag("intro_seen")
	if GameState.slot != null:
		SaveStore.save_slot(GameState.slot)
	SceneRouter.go_game(get_tree(), GameState.mode)

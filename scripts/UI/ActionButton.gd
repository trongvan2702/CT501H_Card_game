class_name ActionButton
extends MarginContainer

signal action_pressed()

enum ActionType { PLAY, DISCARD, CONTINUE, MAIN_PLAY, SETTINGS, EXIT, NEW_RUN, MAIN_MENU, MOVE_TO_MATCH, ENDLESS_MODE}

@export var action_type: ActionType = ActionType.PLAY
# (Tùy chọn) Cho phép đổi ảnh riêng cho từng nút ngoài Inspector nếu muốn khác mặc định
@export var override_texture: Texture2D = null

@onready var bg_panel: PanelContainer = $Background
@onready var title_label: Label = $Background/VBoxContainer/ActionTitle
@onready var sub_label: Label = $Background/VBoxContainer/SubText
@onready var click_area: Button = $Button 

const TINT_NORMAL := Color(1.0, 1.0, 1.0)
const TINT_HOVER := Color(1.2, 1.2, 1.2)
const TINT_DISABLED := Color(0.45, 0.45, 0.45, 0.85) # Làm tối khung gỗ khi khóa nút
const TINT_DISCARD := Color(0.85, 0.65, 0.65)        # Ám đỏ nhẹ cho nút Discard (tùy chọn)

const TEXT_COLOR_ACTIVE := Color(1.0, 1.0, 1.0) 
const TEXT_COLOR_DISABLED := Color(0.55, 0.55, 0.55)

var is_active: bool = false
var is_hovered: bool = false
var base_tint: Color = TINT_NORMAL

func _ready() -> void:
	pivot_offset = size / 2.0
	
	# Nếu nút này có gán ảnh riêng ngoài Inspector thì nhân bản StyleBox để không ảnh hưởng nút khác
	if override_texture != null:
		var custom_style = bg_panel.get_theme_stylebox("panel").duplicate() as StyleBoxTexture
		if custom_style:
			custom_style.texture = override_texture
			bg_panel.add_theme_stylebox_override("panel", custom_style)
	
	match action_type:
		ActionType.PLAY:
			title_label.text = "SERVE"
			sub_label.visible = true
		ActionType.DISCARD:
			title_label.text = "DISCARD"
			sub_label.visible = false
		ActionType.CONTINUE:
			title_label.text = "CONTINUE"
			sub_label.visible = false
		ActionType.MAIN_PLAY:
			title_label.text = "PLAY"
			sub_label.visible = false
		ActionType.SETTINGS:
			title_label.text = "SETTINGS"
			sub_label.visible = false
		ActionType.EXIT:
			title_label.text = "EXIT"
			sub_label.visible = false
		ActionType.NEW_RUN:
			title_label.text = "NEW RUN"
			sub_label.visible = false
		ActionType.MAIN_MENU:
			title_label.text = "MAIN MENU"
			sub_label.visible = false
		ActionType.MOVE_TO_MATCH:
			title_label.text = "OPEN DOORS"
			sub_label.visible = false
		ActionType.ENDLESS_MODE:
			title_label.text = "ENDLESS MODE"
			sub_label.visible = false
			
	click_area.mouse_entered.connect(_on_mouse_entered)
	click_area.mouse_exited.connect(_on_mouse_exited)
	click_area.pressed.connect(_on_pressed)
	
	update_state(0, 0)

func update_state(selected_count: int, actions_left: int) -> void:
	match action_type:
		ActionType.PLAY:
			sub_label.text = "%d / 5 Ingredients" % selected_count
			is_active = (selected_count > 0 and actions_left > 0)
			base_tint = TINT_NORMAL if is_active else TINT_DISABLED
			
		ActionType.DISCARD:
			sub_label.visible = false
			is_active = (selected_count > 0 and selected_count <= 5 and actions_left > 0)
			base_tint = TINT_NORMAL if is_active else TINT_DISABLED
			
		_:
			sub_label.visible = false
			is_active = true
			base_tint = TINT_NORMAL
		
	var current_text_color = TEXT_COLOR_ACTIVE if is_active else TEXT_COLOR_DISABLED
	title_label.add_theme_color_override("font_color", current_text_color)
	sub_label.add_theme_color_override("font_color", current_text_color)
	
	click_area.disabled = not is_active
	
	if not is_active:
		is_hovered = false
	_update_visual_state()

func _update_visual_state() -> void:
	var target_scale := Vector2.ONE
	var target_modulate := base_tint
	
	if is_hovered and is_active:
		target_scale = Vector2(1.05, 1.05)
		target_modulate = base_tint * 1.2 # Giữ màu gốc của loại nút và làm sáng lên 20%
		z_index = 5
	else:
		z_index = 0
		
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", target_scale, 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(bg_panel, "modulate", target_modulate, 0.1).set_trans(Tween.TRANS_SINE)

func _on_mouse_entered() -> void:
	if is_active:
		is_hovered = true
		_update_visual_state()

func _on_mouse_exited() -> void:
	is_hovered = false
	_update_visual_state()

func _on_pressed() -> void:
	AudioManager.play_button_click()
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)
	tween.tween_property(self, "scale", (Vector2(1.05, 1.05) if is_hovered else Vector2.ONE), 0.05).set_delay(0.05)
	
	action_pressed.emit()

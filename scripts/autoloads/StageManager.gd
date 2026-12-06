extends Node

const ALL_BOSSES: Array[String] = [
	"boss_downgrade_recipe",
	"boss_limit_hand_size",
	"boss_discard_random",
	"boss_ingredient_tax",
	"boss_limit_draw",
	"boss_fatigue",
	"boss_vegetarian",
	"boss_beefTax"
]

var current_stage: int = 0
var base_target_score: Array[float] = [300, 800, 2000, 5000, 11000, 20000, 35000, 50000]
var base_mult: Array[float] = [0.75, 1.0, 1.5]

var current_boss: ItemInstance = null
var boss_pool: Array[String] = []

func start_new_run(custom_stage: int = 0) -> void:
	current_stage = custom_stage
	boss_pool.clear()
	_refill_boss_pool()
	_setup_stage_rules()

func advance_to_next_stage() -> void:
	current_stage += 1
	_setup_stage_rules()

func _setup_stage_rules() -> void:
	if (current_stage + 1) % 3 == 0:
		_roll_new_boss()
	else:
		current_boss = null

func _refill_boss_pool(avoid_id: String = "") -> void:
	boss_pool = ALL_BOSSES.duplicate()
	boss_pool.shuffle()
	# Tránh bốc trùng ngay con Boss vừa gặp ở cuối vòng trước
	if avoid_id != "" and boss_pool.size() > 1 and boss_pool[0] == avoid_id:
		var swap_idx := randi_range(1, boss_pool.size() - 1)
		boss_pool[0] = boss_pool[swap_idx]
		boss_pool[swap_idx] = avoid_id

func _roll_new_boss() -> void:
	if boss_pool.is_empty():
		_refill_boss_pool()
	
	var next_boss_id: String = boss_pool.pop_front()
	
	if boss_pool.is_empty():
		_refill_boss_pool(next_boss_id)
	
	current_boss = ItemDB.create_item_instance(next_boss_id)
	if current_boss != null:
		current_boss.is_boss_modifier = true

func peek_next_boss() -> String:
	if boss_pool.is_empty():
		_refill_boss_pool()
	return boss_pool[0]

func get_current_target_score() -> float:
	var tier: int = current_stage / 3
	var base_score: float = 0.0
	
	if tier < base_target_score.size():
		base_score = base_target_score[tier]
	else:
		var ante_8_score: float = base_target_score.back()
		var n: float = float(tier - (base_target_score.size() - 1))
		var growth: float = 1.6 + pow(0.75 * n, 1.0 + 0.2 * n)
		base_score = ante_8_score * pow(growth, n)
	
	return base_score * base_mult[current_stage % 3]

func get_stage_reward(stage_index: int = -1) -> int:
	if stage_index < 0:
		stage_index = current_stage
	return (stage_index % 3) + 3

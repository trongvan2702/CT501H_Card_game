extends ItemInstance
class_name SpiceRackItem

const SPICE_IDS: Array[String] = ["salt", "chili"]
const MULT_BONUS: float = 1.0

func on_play(_ingredients: Array[IngredientInstance]) -> TriggerResult:
	set_state("spices_this_play", 0)
	return TriggerResult.new()

func on_ingredient_scored(ingredient: IngredientInstance) -> TriggerResult:
	if ingredient == null or ingredient.ingredient_data == null:
		return TriggerResult.new()
	if ingredient.ingredient_data.ingredient_id not in SPICE_IDS:
		return TriggerResult.new()

	var spice_count: int = get_state("spices_this_play", 0) + 1
	set_state("spices_this_play", spice_count)
	if spice_count >= 2:
		return TriggerResult.new(0.0, MULT_BONUS, "Spice Rack +1 Mult")
	return TriggerResult.new()

extends ItemInstance
class_name HarvestBasketItem

const MULT_BONUS: float = 12.0

func on_play(ingredients: Array[IngredientInstance]) -> TriggerResult:
	var has_cabbage := false
	var has_tomato := false

	for ingredient in ingredients:
		if ingredient == null or ingredient.ingredient_data == null:
			continue
		match ingredient.ingredient_data.ingredient_id:
			"cabbage": has_cabbage = true
			"tomato": has_tomato = true

	if has_cabbage and has_tomato:
		return TriggerResult.new(0.0, MULT_BONUS, "Harvest Basket +12 Mult")
	return TriggerResult.new()

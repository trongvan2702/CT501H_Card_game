extends ItemInstance
class_name RiceCookerItem

const MULT_BONUS: float = 10.0

func on_play(ingredients: Array[IngredientInstance]) -> TriggerResult:
	var rice_count := 0
	for ingredient in ingredients:
		if ingredient != null and ingredient.ingredient_data != null:
			if ingredient.ingredient_data.ingredient_id == "rice":
				rice_count += 1

	if rice_count >= 2:
		return TriggerResult.new(0.0, MULT_BONUS, "Rice Cooker +10 Mult")
	return TriggerResult.new()

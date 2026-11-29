extends ItemInstance

func on_ingredient_scored(ingredient: IngredientInstance) -> TriggerResult:
	var result := TriggerResult.new()
	result.triggered = true
	result.text = "-1$"
	result.custom_effects["add_money"] = -1
	return result

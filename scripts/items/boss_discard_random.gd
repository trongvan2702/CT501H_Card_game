extends ItemInstance

func on_play(cards: Array[IngredientInstance]) -> TriggerResult:
	var result := TriggerResult.new()
	result.triggered = true
	result.text = "Discard 2!"
	result.custom_effects = {
		"discard_random_cards": 2
	}
	return result

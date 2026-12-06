extends ItemInstance
class_name LastChanceItem

# Cộng +15 additive Mult mỗi lượt Play khi không còn lượt Discard.
func on_play(cards: Array[IngredientInstance]) -> TriggerResult:
	var result = TriggerResult.new()
	if GameManager.discards_left <= 0:
		result.mult = 15.0
		result.text = "Last Chance +15 Mult"
		result.triggered = true
	return result

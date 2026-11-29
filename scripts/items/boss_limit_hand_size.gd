extends ItemInstance

func on_stage_start() -> TriggerResult:
	var result := TriggerResult.new()
	result.triggered = true
	result.text = "Hand Size: 6"
	result.custom_effects = {
		"set_max_hand_size": 6
	}
	return result

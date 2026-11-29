extends ItemInstance

func on_stage_start() -> TriggerResult:
	var result := TriggerResult.new()
	result.triggered = true
	result.text = "Max Draw: 3"
	result.custom_effects["set_max_draw"] = 3
	return result

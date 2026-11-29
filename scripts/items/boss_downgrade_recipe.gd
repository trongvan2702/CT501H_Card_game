extends ItemInstance

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	var result := TriggerResult.new()
	if RecipeDB.get_recipe_level(recipe.recipe_id) > 1:
		result.triggered = true
		result.text = "Level Down!"
		result.custom_effects = {
			"downgrade_recipe": recipe
		}
	return result

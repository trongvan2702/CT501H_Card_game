extends ItemInstance
class_name BeefMasterItem

const TARGET_RECIPES: Array[String] = [
	"beef_skillet",
	"beef_chili",
	"hearty_stew"
]

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	var result = TriggerResult.new()
	if recipe.recipe_id in TARGET_RECIPES:
		result.x_mult = true
		result.mult = 2.0
		result.triggered = true
	else:
		result.triggered = false
	return result

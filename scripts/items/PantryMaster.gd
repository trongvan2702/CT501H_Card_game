extends ItemInstance
class_name PantryMasterItem

const TARGET_RECIPES: Array[String] = [
	"omelette",
	"egg_rice"
]
const MULT_BONUS: float = 5.0

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	if recipe.recipe_id in TARGET_RECIPES:
		return TriggerResult.new(0.0, MULT_BONUS, "Pantry recipe +5 Mult")
	return TriggerResult.new()

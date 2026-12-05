extends ItemInstance
class_name GardenersHandbookItem

const TARGET_RECIPES: Array[String] = [
	"fresh_salad",
	"garden_seasoning",
	"garden_harvest_bowl"
]
const MULT_BONUS: float = 5.0

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	if recipe.recipe_id in TARGET_RECIPES:
		return TriggerResult.new(0.0, MULT_BONUS, "Garden recipe +5 Mult")
	return TriggerResult.new()

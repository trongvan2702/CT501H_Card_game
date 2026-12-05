extends ItemInstance
class_name ChickenCoopFeastItem

const TARGET_RECIPES: Array[String] = [
	"chicken_rice_bowl",
	"chicken_supper",
	"chili_chicken",
	"hearty_stew"
]
const MULT_BONUS: float = 4.0

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	if recipe.recipe_id in TARGET_RECIPES:
		return TriggerResult.new(0.0, MULT_BONUS, "Chicken recipe +4 Mult")
	return TriggerResult.new()

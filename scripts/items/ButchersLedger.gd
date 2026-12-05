extends ItemInstance
class_name ButchersLedgerItem

const TARGET_RECIPES: Array[String] = [
	"beef_skillet",
	"beef_chili",
	"hearty_stew"
]
const MULT_BONUS: float = 4.0

func on_recipe_scored(recipe: RecipeData) -> TriggerResult:
	if recipe.recipe_id in TARGET_RECIPES:
		return TriggerResult.new(0.0, MULT_BONUS, "Beef recipe +4 Mult")
	return TriggerResult.new()

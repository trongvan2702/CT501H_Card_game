extends ItemInstance
class_name SecondServingItem

const MULT_BONUS: float = 10.0

func on_play(_ingredients: Array[IngredientInstance]) -> TriggerResult:
	set_state("recipes_this_play", 0)
	return TriggerResult.new()

func on_recipe_scored(_recipe: RecipeData) -> TriggerResult:
	var recipe_count: int = get_state("recipes_this_play", 0) + 1
	set_state("recipes_this_play", recipe_count)

	if recipe_count >= 2:
		return TriggerResult.new(0.0, MULT_BONUS, "Second recipe +10 Mult")
	return TriggerResult.new()

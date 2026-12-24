class_name SfxBankData
extends Resource
## Banco de receitas de SFX procedural. Instancia padrao: sfx_bank.tres.
## AudioDirector pre-renderiza todas no _ready; SfxSynth guarda para a cena seguinte.

@export var recipes: Array[SfxRecipeData] = []


func get_recipe(recipe_id: StringName) -> SfxRecipeData:
	for recipe: SfxRecipeData in recipes:
		if recipe != null and recipe.id == recipe_id:
			return recipe
	return null


func recipe_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for recipe: SfxRecipeData in recipes:
		if recipe != null:
			ids.append(recipe.id)
	return ids

extends Control
class_name ShopUI

var _is_rerolling: bool = false

@onready var shop_shelf = $ShopShelf
@onready var gold_label = $Gold
@onready var reroll_button = $GridContainer/RerollButton

# Draft Overlay UI
@onready var draft_overlay = $DraftOverlay
@onready var draft_title = $DraftOverlay/VBoxContainer/DraftTitle
@onready var draft_choices_tray = $DraftOverlay/VBoxContainer/DraftChoices


@onready var view_deck_btn = $ViewDeckButton
@onready var deck_viewer_ui = $DeckViewerUI
@onready var active_menu_ui = $ActiveMenuUI
@onready var game_hud = $GameHud
@onready var item_tray = $ItemTrayWrapper
@onready var shop_shelf_ui = $ShopShelfUI

func _ready() -> void:
	ShopManager.shop_updated.connect(_on_shop_manager_updated)
	ShopManager.sig_buy_recipe_pack.connect(_on_open_recipe_pack)
	ShopManager.sig_buy_ingredient_pack.connect(_on_open_ingredient_pack)
	ShopManager.sig_remove_card.connect(_on_open_card_removal)
	
	item_tray.item_sold.connect(func(): game_hud.update_money())
	game_hud.update_stage_info()
	view_deck_btn.deck_opened.connect(_on_view_deck_opened)
	
	shop_shelf_ui.item_buy_requested.connect(_on_shop_item_clicked)
	
	ShopManager.reset_shop()
	_update_display_labels()
	item_tray.refresh_tray()
	

# ==========================================
# KHU VỰC LẮNG NGHE & VẼ MÀN HÌNH (UI)
# ==========================================

func _update_display_labels() -> void:
	game_hud.update_money()
	active_menu_ui.refresh_menu()
	view_deck_btn.update_counts(GameManager.player_deck.size())

func _on_shop_manager_updated() -> void:
	shop_shelf_ui.render_shelf(_is_rerolling)
	_is_rerolling = false
	_update_display_labels()

func _on_open_recipe_pack() -> void:
	draft_title.text = "Recipe Pack: Select 1 item to Unlock or Upgrade"
	_render_draft_choices("recipe")

func _on_open_ingredient_pack() -> void:
	draft_title.text = "Ingredient Pack: Choose 1 card to add to your deck"
	_render_draft_choices("ingredient")

func _on_open_card_removal() -> void:
	draft_title.text = "Card Removal: Choose 1 card to PERMANENTLY REMOVE"
	_render_draft_choices("removal")

# Tạo UI cho phần Item trong Shop
func _render_shop_items() -> void:
	for child in shop_shelf.get_children():
		child.queue_free()
		
	# Đọc dữ liệu từ ShopSystem để vẽ
	for item_data in ShopManager.current_shop_items:
		var vbox = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		
		var card = ItemCard.create_from_data(item_data)
		card.is_shop_item = true
		
		# Khi thẻ phát tín hiệu xin mua, chuyển nó cho hàm xử lý của UI
		var cost = item_data.price # Giả sử Data có sẵn price
		card.buy_requested.connect(_on_shop_card_buy_requested.bind(item_data, cost))
		
		var price_label = Label.new()
		price_label.text = str(cost) + " Vàng"
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		
		vbox.add_child(card)
		vbox.add_child(price_label)
		shop_shelf.add_child(vbox)

# Hàm hứng tín hiệu khi người chơi bấm vào thẻ trên kệ
func _on_shop_card_buy_requested(card: ItemCard, item_data: ItemData, cost: int) -> void:
	if GameManager.currency < cost:
		print("Không đủ tiền!")
		return
	
	if GameManager.active_items.size() >= GameManager.max_active_items:
		return
	
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	
	var wrapper_vbox = card.get_parent()
	
	
	wrapper_vbox.pivot_offset = wrapper_vbox.size / 2.0 
	
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(wrapper_vbox, "scale", Vector2(0, 0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(wrapper_vbox, "modulate:a", 0.0, 0.2)
	
	
	tween.chain().tween_callback(func():
		ShopManager.buy_item(item_data, cost)
		if GameManager.active_items.size() > 0:
			var newly_bought_item = GameManager.active_items[-1]
			item_tray.add_new_item(newly_bought_item)
	)

func _on_reroll_button_pressed() -> void:
	ShopManager.reroll_items()

func _render_draft_choices(draft_type: String) -> void:
	draft_overlay.visible = true # Bật màn hình bốc thẻ
	
	# Dọn sạch khay bốc bài cũ
	for child in draft_choices_tray.get_children():
		child.queue_free()
		
	# Lấy danh sách 3 lá bài từ Két sắt
	var choices = ShopManager.current_draft_choices
	
	for i in range(choices.size()):
		var choice = choices[i]
		if draft_type == "recipe":
			var recipe_card = RecipeCard.create_from_data(choice)
			recipe_card.card_clicked.connect(_on_recipe_card_draft_selected.bind(draft_type, i))
			draft_choices_tray.add_child(recipe_card)
		else:
			var card = IngredientCard.create_from_instance(choice)
			card.mouse_filter = Control.MOUSE_FILTER_PASS
			card.card_clicked.connect(_on_ingredient_card_draft_selected.bind(draft_type, i))
			draft_choices_tray.add_child(card)

func _on_skip_button_pressed() -> void:
	ShopManager.skip_draft_choice()
	draft_overlay.visible = false

func _on_change_button_pressed() -> void:
	#StageManager.advance_to_next_stage()
	get_tree().change_scene_to_file("res://scenes/MatchManager.tscn")


func _on_ingredientt_pack_pressed() -> void:
	ShopManager.buy_ingredient_pack()
	_update_display_labels()


func _on_recipe_pack_pressed() -> void:
	ShopManager.buy_recipe_pack()
	_update_display_labels()


func _on_remove_card_pressed() -> void:
	ShopManager.buy_card_removal()
	_update_display_labels()

# Hàm xử lý khi bấm vào IngredientCard (dùng riêng cho tín hiệu của IngredientCard)
func _on_ingredient_card_draft_selected(card_node: IngredientCard, draft_type: String, choice_index: int) -> void:
	# Bỏ qua tham số card_node (do signal card_clicked phát ra) và gọi hàm xử lý chung
	_process_draft_selection(draft_type, choice_index)

# Hàm xử lý khi bấm vào RecipeCard (dùng riêng cho tín hiệu của RecipeCard)
func _on_recipe_card_draft_selected(card_node: RecipeCard, draft_type: String, choice_index: int) -> void:
	# Bỏ qua tham số card_node (do signal card_clicked phát ra) và gọi hàm xử lý chung
	_process_draft_selection(draft_type, choice_index)

# Hàm xử lý logic chung sau khi bốc bài
func _process_draft_selection(draft_type: String, choice_index: int) -> void:
	match draft_type:
		"recipe": ShopManager.select_recipe_choice(choice_index)
		"ingredient": ShopManager.select_ingredient_choice(choice_index)
		"removal": ShopManager.select_removal_choice(choice_index)
		
	draft_overlay.visible = false
	_update_display_labels()

func _on_view_deck_opened() -> void:
	deck_viewer_ui.open_viewer(DeckViewerUI.ViewMode.SHOP)
	pass

func _on_shop_item_clicked(shop_ui_node: ShopItemUI) -> void:
	var product = shop_ui_node.current_product
	var p_type = product.get("type", "")
	var price = product.get("price", 0)
	
	match p_type:
		"item":
			shop_ui_node.play_sold_animation()
			ShopManager.buy_item(product.get("data"), price)
			GameManager.record_purchase()
			if GameManager.active_items.size() > 0:
				item_tray.add_new_item(GameManager.active_items[-1])
			shop_shelf_ui.refresh_availability()
			_update_display_labels()
			
		"recipe_pack":
			shop_ui_node.play_sold_animation()
			ShopManager.buy_recipe_pack()
			GameManager.record_purchase()
			shop_shelf_ui.refresh_availability()
			_update_display_labels()
			
		"ingredient_pack":
			shop_ui_node.play_sold_animation()
			ShopManager.buy_ingredient_pack()
			GameManager.record_purchase()
			shop_shelf_ui.refresh_availability()
			_update_display_labels()
			
		"remove":
			ShopManager.buy_card_removal()
			shop_shelf_ui.refresh_availability()
			_update_display_labels()
			
		"reroll":
			if _is_rerolling:
				return
			_is_rerolling = true
			
			await shop_shelf_ui.play_reroll_out_animation()
			
			ShopManager.reroll_items()
			GameManager.record_reroll()

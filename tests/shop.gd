extends SceneTree

const Shop := preload("res://UI/ShopMenu.gd")

func _initialize():
	check_catalog.call_deferred()

func check_catalog():
	var shop := Shop.new()
	root.add_child(shop)
	shop.open()
	shop.select_mode(true)
	for killers in [false,true]:
		shop.select_team(killers)
		for id in (Shop.Roster.KILLERS if killers else Shop.Roster.SURVIVORS):
			shop.select_character(id)
			await process_frame
			await process_frame
			var extras: Array = Shop.Wallet.EXTRA_SKINS.get(id,[])
			assert(shop.cards.get_child_count() == extras.size()+2)
			assert(shop.buy_button.get_global_rect().end.y <= root.get_visible_rect().end.y)
			for card in shop.cards.get_children():
				card.pressed.emit()
				assert(shop.skin_id == card.get_meta("skin"))
				assert(shop.character_title.text.ends_with(card.get_node("Label").text))
	shop.free()
	print("PASS shop catalog, selection and action button layout")
	quit()

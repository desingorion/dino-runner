extends Node
## Captura interna para comprobar composición, tamaño y colores de V20.3.


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(4)
	GameManager.state = GameManager.State.PLAYING
	GameManager.state_changed.emit(GameManager.state)
	await _frames(30)
	GameManager.collect_pickup(GameConfig.PickupType.PURPLE_BILL)
	GameManager.score = 2322
	GameManager.score_changed.emit(GameManager.score)
	GameManager.coins = 43
	GameManager.coins_changed.emit(GameManager.coins)
	GameManager.green_bills = 2
	GameManager.cups = 1
	GameManager.pickup_collected.emit(GameConfig.PickupType.GOLD)
	GameManager.size_multiplier = 1.22
	GameManager.size_target = 1.35
	await _frames(12)
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png("res://tests/preview_hud.png")

	GameManager.flight_left = 0.0
	GameManager._flying = false
	GameManager.flight_changed.emit(false)
	GameManager.collect_pickup(GameConfig.PickupType.CUP)
	await _frames(4)
	(main.get_node("Player") as Player)._update_appearance()
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png("res://tests/preview_gold.png")
	get_tree().quit()


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame

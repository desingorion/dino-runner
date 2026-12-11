extends Node3D
## Escena principal: al cargarse deja el juego en el menú, o arranca directo
## la carrera si venimos de "Reintentar".


func _ready() -> void:
	var suspense := SuspenseAudio.new()
	suspense.name = "SuspenseAudio"
	add_child(suspense)
	Engine.max_fps = 60
	var combat := AirCombat.new()
	combat.name = "AirCombat"
	add_child(combat)
	var enemy_fire := EnemyFire.new()
	enemy_fire.name = "EnemyFire"
	add_child(enemy_fire)
	var skyline := MexicoSkyline.new()
	skyline.name = "MexicoSkyline"
	add_child(skyline)
	var warmup := GraphicsWarmup.new()
	add_child(warmup)
	GameManager.enter_menu()
	if GameManager.consume_quick_restart():
		GameManager.start_run()

extends SceneTree
# Pruebas del nickname y de la tabla de puntajes guardada en disco
var gm
var fails := 0
var passed := 0
func ck(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL "), m)
	if c: passed += 1
	else: fails += 1
func fr(n: int) -> void:
	for i in n: await physics_frame
func wipe() -> void:
	var path := ProjectSettings.globalize_path("user://dino_runner.cfg")
	if FileAccess.file_exists("user://dino_runner.cfg"): DirAccess.remove_absolute(path)
func fresh_gm() -> Node:
	var inst: Node = load("res://scripts/autoload/game_manager.gd").new()
	root.add_child(inst)
	await process_frame   # su _ready carga el archivo guardado, como al abrir el juego
	return inst
func finish_run(g, points: int) -> void:
	g.state = g.State.PLAYING
	g.score = points
	g.end_run()
func _initialize() -> void: run()
func run() -> void:
	gm = root.get_node("GameManager")
	print("# Nickname")
	var s: Callable = gm.sanitize_nickname
	ck(gm.sanitize_nickname("  ana_01  ") == "ANA_01", "limpia espacios y pasa a mayusculas")
	ck(gm.sanitize_nickname("a@b#c$") == "ABC", "quita simbolos")
	ck(gm.sanitize_nickname("ABCDEFGHIJKLMNOP") == "ABCDEFGHIJKL", "maximo 12 caracteres")
	ck(gm.sanitize_nickname("   ") == "JUGADOR" and gm.sanitize_nickname("@@@") == "JUGADOR", "vacio -> JUGADOR")
	ck(gm.sanitize_nickname("ñandú") == "ÑANDÚ", "acepta ñ y acentos")

	print("# Guardado en disco")
	wipe()
	var g1 = await fresh_gm()
	ck(g1.scores.is_empty() and g1.highscore == 0 and g1.nickname == "JUGADOR", "sin archivo: tabla vacia y nombre por defecto")
	g1.set_nickname("Robert")
	finish_run(g1, 500)
	finish_run(g1, 300)
	finish_run(g1, 900)
	finish_run(g1, 0)
	var rank_before: int = g1.last_rank
	finish_run(g1, 1000)
	ck(g1.last_rank == 1 and g1.is_new_record, "un puntaje mayor ocupa el puesto 1 y marca nuevo record")
	ck(g1.scores.size() == 4 and g1.scores[0]["score"] == 1000 and g1.scores[3]["score"] == 300, "tabla ordenada de mayor a menor y la partida de 0 puntos no se guarda")
	var g2 = await fresh_gm()   # "reabrir el juego"
	ck(g2.nickname == "ROBERT", "el nickname sigue guardado tras reabrir (%s)" % g2.nickname)
	ck(g2.scores.size() == 4 and g2.scores[0]["name"] == "ROBERT" and g2.scores[0]["score"] == 1000 and g2.highscore == 1000, "los puntajes siguen guardados tras reabrir (récord %d de %s)" % [g2.highscore, g2.best_name()])
	g2.set_nickname("Ana")
	finish_run(g2, 700)
	ck(g2.scores[2]["name"] == "ANA" and g2.scores[2]["score"] == 700 and g2.last_rank == 3, "otro jugador entra en el puesto 3 con su nombre")
	for i in 12:
		finish_run(g2, 100 + i)
	ck(g2.scores.size() == 10 and g2.scores[0]["score"] == 1000, "la tabla se limita a 10 puntajes y conserva los mejores")
	var g3 = await fresh_gm()
	ck(g3.scores.size() == 10 and g3.scores[2]["name"] == "ANA", "el top 10 completo sobrevive a otro reinicio")
	g1.free(); g2.free(); g3.free()

	print("# Migracion del record antiguo")
	wipe()
	var legacy := ConfigFile.new()
	legacy.set_value("stats", "highscore", 777)
	legacy.save("user://dino_runner.cfg")
	var g4 = await fresh_gm()
	ck(g4.highscore == 777 and g4.scores.size() == 1 and g4.scores[0]["name"] == "---", "el record de una version anterior se conserva (777)")
	g4.free()

	print("# Pantallas")
	wipe()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	await fr(5)
	var edit: LineEdit = main.get_node("UI/StartScreen").get_node("%NicknameEdit")
	edit.text = "  dino  rex  "
	edit.text_submitted.emit(edit.text)
	ck(gm.nickname == "DINO  REX" or gm.nickname == "DINO REX" or gm.nickname.begins_with("DINO"), "escribir en el campo y pulsar Enter guarda el nickname (%s)" % gm.nickname)
	ck(edit.max_length == 12, "el campo limita a 12 caracteres")
	gm.state = gm.State.PLAYING; gm.state_changed.emit(gm.state)
	gm.score = 1234
	gm.end_run()
	await fr(80)
	var go = main.get_node("UI/GameOverScreen")
	ck(go.visible and go.get_node("%NickLabel").text == gm.nickname, "fin de partida muestra el nickname (%s)" % go.get_node("%NickLabel").text)
	ck(go.get_node("%RankLabel").text.begins_with("PUESTO #1"), "y el puesto guardado (%s)" % go.get_node("%RankLabel").text)
	ck(go.get_node("%RankingLabel").text.contains(gm.nickname) and go.get_node("%RankingLabel").text.contains("1234"), "fin de partida muestra la tabla de records")
	ck(main.get_node("UI/Hud").get_node("%BestLabel").text.contains("1234"), "el HUD muestra el record con nombre (%s)" % main.get_node("UI/Hud").get_node("%BestLabel").text)
	print("\nRESULTADO SAVE: %d OK, %d FALLOS" % [passed, fails])
	wipe()
	quit(fails)

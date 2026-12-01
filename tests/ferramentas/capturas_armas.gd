extends Node
## Folha de contato das famílias de arma na mão do herói.
func _ready() -> void: _rodar()
func _rodar() -> void:
	await get_tree().create_timer(0.8).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.5).timeout
	UIManager.fechar_tudo(); UIManager.hud_visivel(false)
	RelogioMundo.pausado = true; RelogioMundo.definir_hora(12.0)
	var heroi = null
	for h in get_tree().get_nodes_in_group("heroi"): heroi = h; break
	if heroi == null:
		print("[armas] heroi ausente"); get_tree().quit(1); return
	var cam := Camera3D.new(); cam.fov = 32.0
	get_tree().current_scene.add_child(cam)
	var dir := ProjectSettings.globalize_path("res://tests/provas/armas")
	DirAccess.make_dir_recursive_absolute(dir)
	for familia in Maestria.FAMILIAS:
		Maestria.familia_atual = familia
		InventoryManager.equipado["arma"] = ItemDB.gerar_item("arma", 2)
		heroi.atualizar_visual_equipamento()
		await get_tree().create_timer(0.5).timeout
		var alvo: Vector3 = heroi.global_position + Vector3(0, 1.0, 0)
		cam.global_position = alvo + heroi.frente() * 3.2 + Vector3(1.6, 0.5, 0)
		cam.look_at(alvo); cam.current = true
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var img = get_viewport().get_texture().get_image()
		if img: img.save_png("%s/%s.png" % [dir, familia])
		print("[armas] ", familia, " ok")
	AudioManager.desligar()
	for _i in 3: await get_tree().process_frame
	get_tree().quit(0)

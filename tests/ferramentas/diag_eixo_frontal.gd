class_name DiagEixoFrontal
extends Node
## Qual lado do modelo é a frente? Duas capturas do MESMO herói com
## rotation.y = 0: uma da câmera em +Z, outra em -Z. Quem mostrar o rosto
## define o eixo. Nada de deduzir pelo código.

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().create_timer(0.6).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	# A cena principal (menu) compartilha o mesmo World3D: sem removê-la, as
	# duas aparecem sobrepostas na captura.
	if get_tree().current_scene:
		get_tree().current_scene.free()
	UIManager.fechar_tudo()
	UIManager.hud_visivel(false)
	var mundo := Node3D.new()
	get_tree().root.add_child(mundo)
	get_tree().current_scene = mundo
	mundo.add_child(WorldStyle.ambiente("vila"))
	RelogioMundo.pausado = true
	RelogioMundo.definir_hora(12.0)
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	var col := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(60, 2, 60)
	col.shape = caixa
	col.position = Vector3(0, -1, 0)
	chao.add_child(col)
	mundo.add_child(chao)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	piso.mesh = plano
	piso.material_override = VilaArte.mat(Color("6b7a52"))
	mundo.add_child(piso)

	var heroi := Heroi.new()
	heroi.set_script(load("res://scripts/heroi.gd"))
	mundo.add_child(heroi)
	heroi.global_position = Vector3.ZERO
	heroi.rotation.y = 0.0
	await get_tree().create_timer(1.0).timeout
	heroi.rotation.y = 0.0

	var cam := Camera3D.new()
	cam.fov = 40.0
	mundo.add_child(cam)
	for caso in [["camera_em_Z_positivo", Vector3(0, 1.5, 3.5)],
			["camera_em_Z_negativo", Vector3(0, 1.5, -3.5)]]:
		cam.global_position = caso[1]
		cam.look_at(Vector3(0, 1.2, 0))
		cam.current = true
		heroi.rotation.y = 0.0
		await get_tree().create_timer(0.4).timeout
		await _salvar("eixo_%s.png" % caso[0])
	# marcador físico: uma esfera em -Z do herói, que é o que o código chama de frente
	var marca := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.25
	marca.mesh = esf
	marca.material_override = VilaArte.mat_luz(Color("ff2a2a"), 3.0)
	mundo.add_child(marca)
	marca.global_position = -heroi.global_transform.basis.z * 1.6 + Vector3(0, 1.2, 0)
	cam.global_position = Vector3(4.0, 2.4, 0.0)
	cam.look_at(Vector3(0, 1.2, 0))
	await get_tree().create_timer(0.4).timeout
	await _salvar("eixo_marcador_menos_z.png")
	print("[eixo] basis.z=", heroi.global_transform.basis.z,
		" menos_basis_z=", -heroi.global_transform.basis.z,
		" marcador_em=", marca.global_position)
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0)

func _salvar(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := ProjectSettings.globalize_path("res://tests/provas")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s" % [dir, nome])
	print("[prova] %s/%s" % [dir, nome])

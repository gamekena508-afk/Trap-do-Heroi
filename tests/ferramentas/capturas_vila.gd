class_name CapturasVila
extends Node
## Capturas de prova: vila em quatro horários do mesmo ponto de vista, diálogo
## com retrato, HUD em jogo e cada tela de interface.
##
## Uso: HERO_CAPTURAS=1 xvfb-run godot --rendering-driver opengl3

const PASTA := "res://tests/provas"
const HORAS := [8.0, 13.0, 18.5, 22.0]
const CAMERAS := {
	"praca": [Vector3(0.0, 4.2, 16.0), Vector3(0.0, 1.8, 0.0)],
	"casas": [Vector3(-15.0, 6.5, 15.0), Vector3(-2.0, 2.0, -2.0)],
	"portao": [Vector3(0.0, 4.6, 36.0), Vector3(0.0, 3.2, 25.0)],
	"orbita": [Vector3(34.0, 26.0, 34.0), Vector3(0.0, 0.0, 0.0)],
}

var _cam: Camera3D

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().create_timer(0.8).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.2).timeout
	RelogioMundo.pausado = true

	_cam = Camera3D.new()
	_cam.fov = 54.0
	get_tree().current_scene.add_child(_cam)
	UIManager.hud_visivel(false)
	for hora in HORAS:
		RelogioMundo.definir_hora(hora)
		# Dá tempo aos NPCs de caminharem para o destino da agenda antes de
		# fotografar: 0,3 s fotografava todo mundo ainda parado na praça.
		await get_tree().create_timer(3.5).timeout
		for nome in CAMERAS:
			_cam.global_position = CAMERAS[nome][0]
			_cam.look_at(CAMERAS[nome][1])
			_cam.current = true
			await get_tree().create_timer(0.2).timeout
			await _salvar("vila_%s_%02dh.png" % [nome, int(hora)])
	_cam.queue_free()

	RelogioMundo.definir_hora(13.0)
	UIManager.hud_visivel(true)
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi:
		heroi.global_position = Vector3(0, 0.3, 6.0)
		heroi.camera.current = true
		# Estado de HUD com conteúdo: dinheiro, item na hotbar, névoa aberta.
		GameState.ganhar_ouro(340)
		InventoryManager.adicionar(ItemDB.gerar_item("arma", 2))
		InventoryManager.adicionar(ReceitaDB.material("sucata", 6))
		InventoryManager.adicionar(ReceitaDB.material("couro", 4))
		InventoryManager.auto_preencher_hotbar()
		Exploracao.visitar(heroi.global_position)
		await get_tree().create_timer(0.6).timeout
		await _salvar("hud_em_jogo.png")

	# diálogo com retrato ao vivo
	var guarda = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if str(n.tipo) == "guarda":
			guarda = n
	if guarda and heroi:
		heroi.global_position = guarda.global_position + guarda.global_transform.basis.z * 2.2
		heroi.look_at(guarda.global_position, Vector3.UP)
		await get_tree().create_timer(0.4).timeout
		guarda.interagir()
		await get_tree().create_timer(1.8).timeout
		await _salvar("dialogo_guarda.png")
		Dialogo.fechar()
		await get_tree().create_timer(0.3).timeout

	# telas de interface, uma a uma
	for tela in ["inventario", "ferreiro", "quests", "mapa", "opcoes", "pausa"]:
		UIManager.abrir(tela)
		await get_tree().create_timer(0.5).timeout
		await _salvar("ui_%s.png" % tela)
		UIManager.fechar_tela(tela)
		await get_tree().create_timer(0.2).timeout

	# menu inicial
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await get_tree().create_timer(1.6).timeout
	await _salvar("menu_inicial.png")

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
	var dir := ProjectSettings.globalize_path(PASTA)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s" % [dir, nome])
	print("[prova] %s/%s" % [dir, nome])

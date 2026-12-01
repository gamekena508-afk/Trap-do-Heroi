class_name CapturasUI
extends Node
## Só as telas de interface, rápido, para revisão de defeito visual.
## Roda no viewport que a linha de comando pedir, então serve para provar
## 1920x1080 e 1280x720 com o mesmo binário.
##
## Uso: HERO_UI=1 xvfb-run godot --rendering-driver opengl3 --resolution 1280x720

const PASTA := "res://tests/provas/ui"
const TELAS := ["inventario", "ferreiro", "quests", "habilidades_tela",
	"codex_tela", "mapa", "opcoes", "pausa",
	"loja", "try_again"]

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	# `--resolution` muda a JANELA, não o viewport: com `stretch canvas_items` e
	# base 1920x1080 o jogo só reduz a imagem, e a interface nunca reflui. Para
	# medir 1280x720 de verdade é preciso mexer em `content_scale_size`.
	var base := OS.get_environment("HERO_UI_BASE")
	if base.contains("x"):
		var partes := base.split("x")
		var tamanho := Vector2i(int(partes[0]), int(partes[1]))
		get_window().content_scale_size = tamanho
		get_window().size = tamanho
		print("[ui] base do viewport = ", tamanho)
	await get_tree().create_timer(0.6).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.0).timeout
	RelogioMundo.pausado = true
	RelogioMundo.definir_hora(13.0)

	# Estado com conteúdo: tela vazia esconde defeito de layout.
	GameState.ganhar_ouro(1240)
	GameState.pocoes = 5
	for tipo in ["arma", "torso", "elmo", "escudo", "arma", "torso"]:
		InventoryManager.adicionar(ItemDB.gerar_item(tipo, -1, true))
	InventoryManager.adicionar(ReceitaDB.material("sucata", 12))
	InventoryManager.adicionar(ReceitaDB.material("couro", 7))
	InventoryManager.adicionar(ReceitaDB.material("osso", 5))
	InventoryManager.adicionar(ReceitaDB.material("cristal", 3))
	InventoryManager.equipar(0)
	InventoryManager.auto_preencher_hotbar()
	ReceitaDB.descobrir("elmo_osso")
	ReceitaDB.descobrir("escudo_cristal")
	QuestDB.aceitar(2)
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi:
		Exploracao.visitar(heroi.global_position)
		heroi.atualizar_visual_equipamento()
	await get_tree().create_timer(0.5).timeout

	var tela := get_viewport().get_visible_rect().size
	var sufixo := "%dx%d" % [int(tela.x), int(tela.y)]
	await _salvar("hud_%s.png" % sufixo)
	for nome in TELAS:
		UIManager.abrir(nome)
		await get_tree().create_timer(0.45).timeout
		await _salvar("%s_%s.png" % [nome, sufixo])
		UIManager.fechar_tela(nome)
		await get_tree().create_timer(0.15).timeout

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

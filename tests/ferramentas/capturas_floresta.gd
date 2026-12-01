class_name CapturasFloresta
extends Node
## Prova visual da floresta: densidade, árvores colhíveis com arte gerada,
## bioma e toco depois de derrubar.
##
## Uso: HERO_FLORESTA=1 xvfb-run godot --rendering-driver opengl3

## ⚠️ DEFEITO DA FERRAMENTA, medido e corrigido em 2026-08-28.
##
## `floresta_chao` não era comparável entre corridas: três execuções da MESMA
## build deram brilho médio 74,1 / 40,6 / 93,0 — amplitude de **52 pontos**.
## `floresta_alto`, vista de cima, repetia dentro de 0,6.
##
## Causa: a câmera se ancorava na posição do herói. Ele caminhava em passos
## fixos, mas quem decide onde ele PARA é a física — árvore no caminho, declive,
## `move_and_slide`. Cada corrida terminava num lugar diferente.
##
## Isso é grave porque o ruído do instrumento (52) era MAIOR que a diferença que
## eu vinha atribuindo a defeito do jogo (29). Conclusão tirada dali era
## invenção.
##
## Correção, em DUAS partes — a primeira sozinha não bastou:
##   1. a câmera se ancora em `ANCORA`, constante do mundo, e não no herói;
##   2. `seed_mundo` é FIXA nesta ferramenta. Sem isso cada corrida gerava um
##      mundo diferente nas mesmas coordenadas, e ancorar a câmera num mundo
##      que muda não compara nada.

const PASTA := "res://tests/provas/floresta"

## Ponto fixo do mundo onde as fotos são tiradas. Constante, e não a posição do
## herói: é isso que torna duas corridas comparáveis.
const ANCORA := Vector3(0.0, 0.0, -132.0)

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().create_timer(0.8).timeout
	GameState.nova_partida()
	# ⚠️ SEGUNDA CAUSA do ruído, medida depois de ancorar a câmera: a amplitude
	# caiu de 52,4 para 19,9 e **não zerou**, e o `floresta_alto` piorou de 0,6
	# para 6,2. Faltava o óbvio — `nova_partida()` sorteia `seed_mundo`, então
	# cada corrida gera um MUNDO DIFERENTE nas mesmas coordenadas.
	#
	# Ancorar a câmera num mundo que muda não compara nada. A semente é fixa
	# aqui, e só aqui: o jogo continua sorteando.
	GameState.seed_mundo = 424242
	MundoPersistente.nova(GameState.seed_mundo)
	InventoryManager.resetar()
	get_tree().change_scene_to_file("res://scenes/floresta.tscn")
	await get_tree().create_timer(3.0).timeout
	RelogioMundo.pausado = true
	RelogioMundo.definir_hora(11.0)
	UIManager.hud_visivel(false)
	print("[cenario] inventario=", JSON.stringify(CenarioLib.inventario()))

	var heroi = get_tree().get_first_node_in_group("heroi")
	var cam := Camera3D.new()
	cam.fov = 58.0
	get_tree().current_scene.add_child(cam)

	# CONSERTO do defeito descrito acima. O herói caminhava em passos de -22 em Z,
	# mas quem decide onde ele PARA é a física: árvore no caminho, declive,
	# `move_and_slide`. Ancorar a câmera nele fazia a foto sair de um lugar
	# diferente a cada corrida.
	#
	# Agora o herói é TELETRANSPORTADO para uma âncora fixa — ele ainda precisa
	# estar lá para os chunks nascerem em volta — e a câmera se ancora na
	# **constante**, não nele.
	for i in 6:
		if heroi:
			heroi.global_position = ANCORA + Vector3(0, 1.2, float(6 - i) * 22.0)
			heroi.velocity = Vector3.ZERO
		await get_tree().create_timer(1.1).timeout
	if heroi:
		heroi.global_position = ANCORA + Vector3(0, 1.2, 0)
		heroi.velocity = Vector3.ZERO
	await get_tree().create_timer(1.2).timeout

	var base: Vector3 = ANCORA
	for par in [["dossel", Vector3(0, 3.0, 26.0), Vector3(0, 3.0, 0)],
			["chao", Vector3(9.0, 2.0, 12.0), Vector3(0, 1.5, 0)],
			["alto", Vector3(26.0, 30.0, 30.0), Vector3(0, 0, 0)]]:
		cam.global_position = base + (par[1] as Vector3)
		cam.look_at(base + (par[2] as Vector3))
		cam.current = true
		await get_tree().create_timer(0.4).timeout
		await _salvar("floresta_%s.png" % str(par[0]))

	# derruba a árvore mais próxima e fotografa o toco
	var alvo: Recurso = null
	var melhor := 1e9
	for r in get_tree().get_nodes_in_group("recursos"):
		if not (r is Recurso) or not r.is_in_group("interagivel"):
			continue
		var d: float = r.global_position.distance_to(base)
		if d < melhor:
			melhor = d
			alvo = r
	if alvo:
		cam.global_position = alvo.global_position + Vector3(5.0, 2.6, 5.0)
		cam.look_at(alvo.global_position + Vector3(0, 2.0, 0))
		await get_tree().create_timer(0.3).timeout
		await _salvar("arvore_antes.png")
		alvo.interagir()
		await get_tree().create_timer(4.5).timeout
		cam.look_at(alvo.global_position + Vector3(0, 0.4, 0))
		await get_tree().create_timer(0.3).timeout
		await _salvar("arvore_toco.png")
		print("[cenario] madeira=", ReceitaDB.contar_material("madeira"))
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

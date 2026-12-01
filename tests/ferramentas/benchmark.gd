class_name Benchmark
extends Node
## Medição de performance (§37): FPS mínimo/médio/1% low, tempo de CPU e GPU por
## quadro, memória, VRAM, draw calls, triângulos e custo por sistema.
##
## Uso: HERO_BENCH=1 godot --rendering-driver opengl3
## A resolução vem de `HERO_BENCH_RES` (ex.: 1280x720). O relatório grava o
## renderizador, o driver e o adaptador de vídeo, porque número sem hardware
## ao lado não quer dizer nada.

const SAIDA := "res://tests/postcheck_performance.json"
const AQUECIMENTO := 1.5
const DURACAO_CENA := 8.0

var relatorio := {"schema_version": 1, "operation": "performance_benchmark", "cenas": {}}

var _amostras: Array[float] = []
var _cpu: Array[float] = []
var _gpu: Array[float] = []
var _draws: Array[float] = []
var _prims: Array[float] = []
var _coletando := false

func _ready() -> void:
	_rodar()

func _process(_delta: float) -> void:
	if not _coletando:
		return
	_amostras.append(Performance.get_monitor(Performance.TIME_FPS))
	_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var rid := get_viewport().get_viewport_rid()
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))

func _rodar() -> void:
	await get_tree().process_frame
	RenderingServer.viewport_set_measure_render_time(
		get_viewport().get_viewport_rid(), true)
	relatorio["timestamp"] = Time.get_datetime_string_from_system(true)
	relatorio["limites_da_medicao"] = [
		"`Performance.TIME_PROCESS` acumula picos (geração de chunk) e não é o "
		+ "tempo de CPU por quadro; use `ms_por_quadro` que vem do FPS.",
		"O adaptador abaixo é o que o Godot pegou NESTE display. Se disser "
		+ "Radeon/renoir, a medição saiu na GPU integrada, não na RTX 3060.",
		"Vsync do compositor limita o FPS máximo; olhe mínimo e 1% baixo.",
	]
	relatorio["ambiente"] = {
		"renderizador": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"driver": RenderingServer.get_video_adapter_api_version(),
		"adaptador": RenderingServer.get_video_adapter_name(),
		"fabricante": RenderingServer.get_video_adapter_vendor(),
		"servidor_de_video": DisplayServer.get_name(),
		"display": OS.get_environment("DISPLAY"),
		"resolucao": [get_viewport().get_visible_rect().size.x,
			get_viewport().get_visible_rect().size.y],
		"cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(),
	}

	GameState.nova_partida()
	InventoryManager.resetar()

	# §20/§38 pedem 30, 60 e 120 FPS. O padrão fica no V-Sync do monitor, então
	# o teto é forçado por `Engine.max_fps` — e registrado no relatório, porque
	# número de FPS sem o teto declarado não diz nada.
	var teto := int(OS.get_environment("HERO_FPS"))
	if teto > 0:
		Engine.max_fps = teto
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	relatorio["teto_fps"] = teto if teto > 0 else 0
	relatorio["occlusion_culling"] = ProjectSettings.get_setting(
		"rendering/occlusion_culling/use_occlusion_culling", false)
	await _medir_cena("vila", "res://scenes/vila.tscn", false)
	await _medir_cena("floresta", "res://scenes/floresta.tscn", true)
	await _medir_horda()

	# Custo por fase da geração de chunk: é ele que explica o engasgo, e sem
	# ele "está lagado" não vira número.
	#
	# Duas coisas que já quebraram aqui: o bloco estava DEPOIS da escrita (o JSON
	# saía sem os dados) e a variável do laço se chamava `f`, que já era o
	# `FileAccess` — erro de análise, e o autoload inteiro parava de compilar.
	var fases := {}
	for fase in Floresta.perf_chunk:
		var d: Dictionary = Floresta.perf_chunk[fase]
		fases[fase] = {
			"chamadas": d["n"],
			"medio_ms": snappedf(float(d["total_us"]) / maxf(float(d["n"]), 1.0) / 1000.0, 0.01),
			"pior_ms": snappedf(float(d["pior_us"]) / 1000.0, 0.01),
			"total_ms": snappedf(float(d["total_us"]) / 1000.0, 0.01),
		}
	relatorio["geracao_de_chunk"] = fases
	relatorio["pior_criacao_inimigo_ms"] = {
		"modelo": snappedf(float(Inimigo.perf.get("modelo", 0)) / 1000.0, 0.01),
		"animacao": snappedf(float(Inimigo.perf.get("anim", 0)) / 1000.0, 0.01),
	}
	for k in ["carregar", "anim_total", "recolorar", "lod_acess"]:
		print("[bench] inimigo/%s: pior=%.2f ms"
			% [k, float(Inimigo.perf.get(k, 0)) / 1000.0])
	print("[bench] pior criacao inimigo: modelo=%.1f ms animacao=%.1f ms"
		% [relatorio["pior_criacao_inimigo_ms"]["modelo"],
		relatorio["pior_criacao_inimigo_ms"]["animacao"]])
	for fase in fases:
		print("[bench] chunk/%s: medio=%.2f ms pior=%.2f ms n=%d"
			% [fase, fases[fase]["medio_ms"], fases[fase]["pior_ms"],
			fases[fase]["chamadas"]])

	var caminho := ProjectSettings.globalize_path(SAIDA)
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(JSON.stringify(relatorio, "\t"))
	f.close()
	print("[bench] relatorio: ", caminho)
	for nome in relatorio["cenas"]:
		var c: Dictionary = relatorio["cenas"][nome]
		print("[bench] %s: fps_medio=%.1f min=%.1f low1=%.1f ms/quadro=%.2f gpu=%.2fms draws=%d tri=%d"
			% [nome, c["fps_medio"], c["fps_minimo"], c["fps_1_por_cento_baixo"],
			c["ms_por_quadro_medio"], c["gpu_ms_medio"], int(c["draw_calls_medio"]),
			int(c["triangulos_medio"])])
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0)

func _medir_cena(nome: String, caminho: String, andar: bool) -> void:
	var t0 := Time.get_ticks_msec()
	get_tree().change_scene_to_file(caminho)
	await get_tree().create_timer(0.1).timeout
	while get_tree().current_scene == null:
		await get_tree().process_frame
	var carregamento := (Time.get_ticks_msec() - t0) / 1000.0
	await get_tree().create_timer(AQUECIMENTO).timeout
	_zerar()
	_coletando = true
	var heroi = get_tree().get_first_node_in_group("heroi")
	var t := 0.0
	var quadros_sem_heroi := 0
	while t < DURACAO_CENA:
		await get_tree().process_frame
		t += get_process_delta_time()
		if not andar:
			continue
		# DEFEITO DO INSTRUMENTO, medido em 2026-08-28: a referência ao herói era
		# guardada UMA vez e usada 20 s depois. Quando ele morria ou a cena o
		# recriava, `global_position` batia num nó liberado, o `_medir_cena`
		# estourava e o relatório **nunca era escrito** — o arquivo em disco
		# ficava com números de horas antes, e eu os reportei como atuais.
		if not is_instance_valid(heroi):
			heroi = get_tree().get_first_node_in_group("heroi")
			quadros_sem_heroi += 1
			continue
		if heroi.get("morto"):
			# Morto não anda; ressuscita para a medição continuar cobrindo
			# geração de chunk em vez de virar medida de tela de morte.
			if heroi.has_method("renascer"):
				heroi.renascer()
			continue
		# Caminha em linha reta: força geração e descarregamento de chunk.
		heroi.global_position += Vector3(0, 0, -14.0) * get_process_delta_time()
	if quadros_sem_heroi > 0:
		print("[bench] AVISO: %d quadros sem herói em '%s'" % [quadros_sem_heroi, nome])
	_coletando = false
	relatorio["cenas"][nome] = _resumo(carregamento)

## Custo específico de uma horda em cena: muitos inimigos animados de uma vez.
func _medir_horda() -> void:
	var cena := get_tree().current_scene
	var heroi = get_tree().get_first_node_in_group("heroi")
	if cena == null or heroi == null:
		return
	var criados: Array = []
	for i in 24:
		var e := Inimigo.new()
		e.set_script(load("res://scripts/inimigo.gd"))
		e.set("variante", "goblin" if i % 2 == 0 else "cavaleiro_trevas")
		cena.add_child(e)
		e.global_position = heroi.global_position + Vector3(
			cos(TAU * i / 24.0) * 12.0, 0, sin(TAU * i / 24.0) * 12.0)
		criados.append(e)
	await get_tree().create_timer(AQUECIMENTO).timeout
	_zerar()
	_coletando = true
	var t := 0.0
	while t < DURACAO_CENA * 0.7:
		await get_tree().process_frame
		t += get_process_delta_time()
	_coletando = false
	var r := _resumo(0.0)
	r["inimigos_animados"] = criados.size()
	var base: Dictionary = relatorio["cenas"].get("floresta", {})
	if base.has("fps_medio") and float(r["fps_medio"]) > 0.0:
		r["custo_ms_por_inimigo"] = snappedf(
			(1000.0 / float(r["fps_medio"]) - 1000.0 / float(base["fps_medio"]))
			/ float(criados.size()), 0.001)
	relatorio["cenas"]["floresta_com_horda"] = r
	for e in criados:
		if is_instance_valid(e):
			e.queue_free()

func _zerar() -> void:
	_amostras.clear()
	_cpu.clear()
	_gpu.clear()
	_draws.clear()
	_prims.clear()

func _resumo(carregamento: float) -> Dictionary:
	if _amostras.is_empty():
		return {"erro": "sem amostras"}
	var ordenado := _amostras.duplicate()
	ordenado.sort()
	var soma := 0.0
	for v in _amostras:
		soma += v
	var idx_low := maxi(int(ordenado.size() * 0.01), 0)
	return {
		"quadros_amostrados": _amostras.size(),
		"fps_medio": snappedf(soma / _amostras.size(), 0.01),
		"fps_minimo": snappedf(ordenado[0], 0.01),
		"fps_1_por_cento_baixo": snappedf(ordenado[idx_low], 0.01),
		"ms_por_quadro_medio": snappedf(1000.0 / maxf(soma / _amostras.size(), 0.001), 0.01),
		"ms_por_quadro_pior": snappedf(1000.0 / maxf(ordenado[0], 0.001), 0.01),
		"time_process_ms_medio": snappedf(_media(_cpu), 0.001),
		"gpu_ms_medio": snappedf(_media(_gpu), 0.001),
		"draw_calls_medio": snappedf(_media(_draws), 0.1),
		"triangulos_medio": snappedf(_media(_prims), 0.1),
		"memoria_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)
			/ 1048576.0, 0.01),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
			/ 1048576.0, 0.01),
		"objetos_na_cena": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"tempo_carregamento_s": snappedf(carregamento, 0.01),
	}

func _media(lista: Array) -> float:
	if lista.is_empty():
		return 0.0
	var s := 0.0
	for v in lista:
		s += v
	return s / lista.size()

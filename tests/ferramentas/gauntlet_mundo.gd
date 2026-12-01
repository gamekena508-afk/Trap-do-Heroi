class_name GauntletMundo
extends Node
## Bateria do mundo vivo (§23 a §28, §33, §36 do documento).
##
## Mede: ciclo dia/noite, rotina de NPC por horário, cristais e área segura,
## acampamento evoluindo, horda a distância, névoa de guerra, diálogo com
## retrato e voz, e save/load no meio de cada sistema.
##
## Uso: HERO_MUNDO=1 godot --headless

const SAIDA := "res://tests/postcheck_mundo.json"

var relatorio := {"schema_version": 1, "operation": "world_systems_gauntlet", "casos": {}}
var falhas: Array[String] = []

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	relatorio["timestamp"] = Time.get_datetime_string_from_system(true)
	await get_tree().create_timer(0.6).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.5).timeout

	print("[mundo] -> _caso_relogio")
	await _caso_relogio()
	print("[mundo] -> _caso_rotina_npc")
	await _caso_rotina_npc()
	print("[mundo] -> _caso_cristais")
	await _caso_cristais()
	print("[mundo] -> _caso_acampamentos_e_hordas")
	await _caso_acampamentos_e_hordas()
	print("[mundo] -> _caso_nevoa")
	await _caso_nevoa()
	print("[mundo] -> _caso_dialogo")
	await _caso_dialogo()
	print("[mundo] -> _caso_hotbar")
	await _caso_hotbar()
	print("[mundo] -> _caso_missoes")
	await _caso_missoes()
	print("[mundo] -> _caso_escala_do_cenario")
	await _caso_escala_do_cenario()
	print("[mundo] -> _caso_coleta_e_venda")
	await _caso_coleta_e_venda()
	print("[mundo] -> _caso_fases_do_chefe")
	await _caso_fases_do_chefe()
	print("[mundo] -> _caso_habilidades")
	await _caso_habilidades()
	print("[mundo] -> _caso_guarda_e_aparo")
	await _caso_guarda_e_aparo()
	print("[mundo] -> _caso_loot_pity")
	await _caso_loot_pity()
	print("[mundo] -> _caso_maestria_de_arma")
	await _caso_maestria_de_arma()
	print("[mundo] -> _caso_rede_do_mundo")
	await _caso_rede_do_mundo()
	print("[mundo] -> _caso_intro_do_chefe")
	await _caso_intro_do_chefe()
	print("[mundo] -> _caso_controle_e_foco")
	await _caso_controle_e_foco()
	print("[mundo] -> _caso_campanha")
	await _caso_campanha()
	print("[mundo] -> _caso_codex")
	await _caso_codex()
	print("[mundo] -> _caso_bugs_do_pai")
	await _caso_bugs_do_pai()
	print("[mundo] -> _caso_save")
	await _caso_save()

	relatorio["falhas"] = falhas
	relatorio["status"] = "PASS" if falhas.is_empty() else "FAIL"
	var caminho := ProjectSettings.globalize_path(SAIDA)
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(JSON.stringify(relatorio, "\t"))
	f.close()
	print("[mundo] relatorio: ", caminho)
	print("[mundo] status: ", relatorio["status"])
	for x in falhas:
		print("[mundo] FALHA: ", x)
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0 if falhas.is_empty() else 1)

# ---------------------------------------------------------------- relógio

func _caso_relogio() -> void:
	RelogioMundo.pausado = true
	var fases: Array[String] = []
	var luzes: Array[float] = []
	var ceu = get_tree().current_scene.find_child("CeuDinamico", true, false)
	if ceu == null:
		for f in get_tree().current_scene.get_children():
			if f is CeuDinamico:
				ceu = f
	var energias: Array[float] = []
	for hora in [2.0, 6.0, 9.0, 13.0, 18.0, 21.0]:
		RelogioMundo.definir_hora(hora)
		await get_tree().process_frame
		fases.append(RelogioMundo.fase())
		luzes.append(snappedf(RelogioMundo.fator_luz(), 0.001))
		if ceu:
			energias.append(snappedf((ceu as CeuDinamico).sol.light_energy, 0.001))
	relatorio["casos"]["relogio"] = {
		"fases": fases, "fator_luz": luzes, "energia_sol": energias,
		"noite_as_22h": _noite_em(22.0), "dia_as_13h": not _noite_em(13.0),
	}
	if fases[0] != "madrugada" or fases[3] != "dia" or fases[5] != "noite":
		falhas.append("fases erradas: %s" % [fases])
	if luzes[0] > 0.01 or luzes[3] < 0.99:
		falhas.append("curva de luz incoerente: %s" % [luzes])
	if energias.size() == 6 and energias[3] <= energias[0]:
		falhas.append("sol não fica mais forte ao meio-dia (%s)" % [energias])
	if not _noite_em(22.0) or _noite_em(13.0):
		falhas.append("e_noite() não acompanha o horário")
	# virada de dia
	var dia_antes := RelogioMundo.dia
	RelogioMundo.avancar(3.0)
	relatorio["casos"]["relogio"]["dia_virou"] = RelogioMundo.dia == dia_antes + 1
	if RelogioMundo.dia != dia_antes + 1:
		falhas.append("passar da meia-noite não incrementou o dia")

func _noite_em(hora: float) -> bool:
	var antes := RelogioMundo.hora
	RelogioMundo.definir_hora(hora)
	var r := RelogioMundo.e_noite()
	RelogioMundo.definir_hora(antes)
	return r

# ------------------------------------------------------------- rotina NPC

func _caso_rotina_npc() -> void:
	var npcs := []
	for n in get_tree().get_nodes_in_group("npcs"):
		if str(n.tipo) != "vaca":
			npcs.append(n)
	if npcs.is_empty():
		falhas.append("nenhum NPC humanoide na vila")
		return
	var amostras := {}
	for hora in [9.0, 12.5, 19.0, 23.0]:
		RelogioMundo.definir_hora(hora)
		await get_tree().create_timer(0.35).timeout
		var linha := []
		for n in npcs:
			linha.append({"tipo": str(n.tipo),
				"destino": [snappedf(n._destino.x, 0.01), snappedf(n._destino.z, 0.01)],
				"atividade": str(n._atividade_atual)})
		amostras[str(hora)] = linha
	relatorio["casos"]["rotina_npc"] = amostras
	var d9: Array = amostras["9.0"]
	var d23: Array = amostras["23.0"]
	var mudou := false
	for i in d9.size():
		if d9[i]["destino"] != d23[i]["destino"]:
			mudou = true
	if not mudou:
		falhas.append("NPC não muda de destino entre 9h e 23h")
	for e in d23:
		if str(e["atividade"]) != "Dormir":
			falhas.append("NPC %s não vai dormir às 23h (%s)" % [e["tipo"], e["atividade"]])
	# caminha de verdade
	RelogioMundo.definir_hora(9.0)
	var n0 = npcs[0]
	var p0: Vector3 = n0.global_position
	n0._destino = p0 + Vector3(5, 0, 0)
	n0._tem_destino = true
	await get_tree().create_timer(2.0).timeout
	var andou: float = n0.global_position.distance_to(p0)
	relatorio["casos"]["rotina_npc"]["metros_andados"] = snappedf(andou, 0.01)
	if andou < 1.5:
		falhas.append("NPC não caminha até o destino (%.2f m em 2 s)" % andou)

# ------------------------------------------------------------------ cristais

func _caso_cristais() -> void:
	# As horas avançadas nos casos anteriores já fizeram hordas baterem no anel
	# (comprovado: integridades gravadas [52,45,0,100,52]). Este caso mede a
	# regra do cristal, então parte de um anel íntegro de propósito.
	CristaisManager.restaurar_todos()
	var antes := CristaisManager.acesos()
	var segura_antes := CristaisManager.area_segura()
	CristaisManager.definir_abrigado(true)
	RelogioMundo.definir_hora(23.0)
	var ameaca_abrigado := CristaisManager.fator_ameaca()
	CristaisManager.definir_abrigado(false)
	var ameaca_fora := CristaisManager.fator_ameaca()
	# derruba um cristal
	CristaisManager.danificar(0, CristaisManager.INTEGRIDADE_MAXIMA)
	await get_tree().process_frame
	var depois := CristaisManager.acesos()
	# derruba todos
	for i in CristaisManager.integridades.size():
		CristaisManager.danificar(i, CristaisManager.INTEGRIDADE_MAXIMA)
	var sem_protecao := not CristaisManager.area_segura()
	var monstro_entra := CristaisManager.monstro_pode_entrar()
	CristaisManager.restaurar_todos()
	relatorio["casos"]["cristais"] = {
		"acesos_inicial": antes, "segura_inicial": segura_antes,
		"acesos_apos_um": depois, "sem_protecao_apos_todos": sem_protecao,
		"monstro_entra_sem_protecao": monstro_entra,
		"ameaca_abrigado_23h": ameaca_abrigado, "ameaca_fora_23h": ameaca_fora,
		"restaurado": CristaisManager.acesos(),
	}
	if antes < 5:
		falhas.append("anel de cristais não tem 5 acesos (%d)" % antes)
	if depois != antes - 1:
		falhas.append("apagar um cristal não reduziu a contagem")
	if not sem_protecao or not monstro_entra:
		falhas.append("proteção não cai quando todos os cristais apagam")
	if ameaca_abrigado != 0.0 or ameaca_fora < 1.0:
		falhas.append("fator de ameaça noturno não distingue abrigado de exposto")
	if CristaisManager.acesos() != 5:
		falhas.append("restaurar_todos não reacendeu o anel")

# ------------------------------------------------- acampamentos e hordas

func _caso_acampamentos_e_hordas() -> void:
	MundoPersistente.nova(12345)
	var inicial := MundoPersistente.acampamentos_ativos().size()
	var pop_inicial := 0
	for a in MundoPersistente.acampamentos_ativos():
		pop_inicial += int(a["populacao"])
	# 48 h de simulação distante, sem o jogador por perto
	RelogioMundo.definir_hora(8.0)
	for i in 96:
		RelogioMundo.avancar(0.5)
	var pop_final := 0
	var nivel_max := 0
	for a in MundoPersistente.acampamentos_ativos():
		pop_final += int(a["populacao"])
		nivel_max = maxi(nivel_max, int(a["nivel"]))
	var hordas := MundoPersistente.hordas_ativas().size()
	var chave := str(MundoPersistente.acampamentos_ativos()[0]["chave"])
	MundoPersistente.destruir_acampamento(chave)
	var restou := MundoPersistente.acampamentos_ativos().size()
	relatorio["casos"]["acampamentos"] = {
		"inicial": inicial, "populacao_inicial": pop_inicial,
		"populacao_apos_48h": pop_final, "nivel_maximo": nivel_max,
		"hordas_criadas": hordas, "apos_destruir": restou,
		"total_com_subacampamentos": MundoPersistente.acampamentos.size(),
	}
	if inicial < 4:
		falhas.append("seed não gerou acampamentos suficientes (%d)" % inicial)
	if pop_final <= pop_inicial and nivel_max < 2:
		falhas.append("acampamentos não evoluíram em 48 h de simulação")
	if hordas == 0:
		falhas.append("nenhuma horda partiu em 48 h com noites no meio")
	if restou != inicial - 1 and restou >= inicial:
		falhas.append("destruir acampamento não removeu do conjunto ativo")
	# Horda criada de propósito, longe, para medir marcha sem depender de sorte.
	var id := MundoPersistente.criar_horda("teste", Vector2(0.0, 260.0),
		["goblin", "goblin", "orc"], "vila")
	var h := MundoPersistente.horda_por_id(id)
	var p0 := Vector2(float(h["pos"][0]), float(h["pos"][1]))
	for i in 8:
		RelogioMundo.avancar(0.5)
	h = MundoPersistente.horda_por_id(id)
	var p1 := Vector2(float(h["pos"][0]), float(h["pos"][1]))
	var andou := p0.distance_to(p1)
	var aproximou: bool = p1.length() < p0.length()
	relatorio["casos"]["acampamentos"]["horda_andou"] = snappedf(andou, 0.01)
	relatorio["casos"]["acampamentos"]["horda_aproximou_da_vila"] = aproximou
	relatorio["casos"]["acampamentos"]["horda_estado"] = str(h.get("estado", ""))
	if andou < 1.0:
		falhas.append("horda criada não marchou na simulação distante (%.2f m)" % andou)
	if not aproximou:
		falhas.append("horda marchou sem se aproximar da vila")

# --------------------------------------------------------------- névoa

func _caso_nevoa() -> void:
	Exploracao.resetar()
	Exploracao.definir_regiao("vila")
	var antes := Exploracao.total_descoberto()
	var heroi = get_tree().get_first_node_in_group("heroi")
	Exploracao.visitar(heroi.global_position if heroi else Vector3.ZERO)
	var depois := Exploracao.total_descoberto()
	Exploracao.visitar(Vector3(200, 0, 200))
	var longe := Exploracao.total_descoberto()
	var conhecida_perto := Exploracao.conhecida("vila", Exploracao.celula_de(Vector3.ZERO))
	var conhecida_longe := Exploracao.conhecida("vila", Exploracao.celula_de(Vector3(999, 0, 999)))
	relatorio["casos"]["nevoa"] = {
		"antes": antes, "apos_visitar": depois, "apos_ir_longe": longe,
		"origem_conhecida": conhecida_perto, "distante_desconhecida": not conhecida_longe,
	}
	if depois <= antes:
		falhas.append("visitar não revelou nenhuma célula")
	if longe <= depois:
		falhas.append("ir para outro lugar não revelou células novas")
	if not conhecida_perto or conhecida_longe:
		falhas.append("névoa não distingue visitado de não visitado")

# --------------------------------------------------------------- diálogo

func _caso_dialogo() -> void:
	var guarda = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if str(n.tipo) == "guarda":
			guarda = n
	if guarda == null:
		falhas.append("guarda ausente para o teste de diálogo")
		return
	RelogioMundo.definir_hora(13.0)
	var heroi = get_tree().get_first_node_in_group("heroi")
	guarda.interagir()
	await get_tree().create_timer(0.4).timeout
	var abriu := Dialogo.ativo
	var tem_texto := Dialogo.historico.size() > 0
	await get_tree().create_timer(0.3).timeout
	var congelou := true
	if heroi:
		var p0: Vector3 = heroi.global_position
		Input.action_press("mover_frente")
		await get_tree().create_timer(0.5).timeout
		Input.action_release("mover_frente")
		congelou = heroi.global_position.distance_to(p0) < 0.2
	var voz := VozNpc.inventario([{"voz": "guarda",
		"texto": str(Dialogo.historico[0]["texto"]) if tem_texto else ""}])
	Dialogo.fechar()
	await get_tree().create_timer(0.2).timeout
	relatorio["casos"]["dialogo"] = {
		"abriu": abriu, "linha_registrada": tem_texto,
		"movimento_bloqueado": congelou, "fechou": not Dialogo.ativo,
		"voz_endpoint": VozNpc.endpoint,
		"voz_em_disco": voz.get("em_disco", 0), "voz_total": voz.get("total", 0),
		"voz_disponivel": VozNpc.disponivel,
		"voz_motivo": VozNpc.ultimo_motivo,
	}
	if not abriu:
		falhas.append("diálogo não abriu ao interagir com o guarda")
	if not tem_texto:
		falhas.append("diálogo não registrou linha no histórico")
	if not congelou:
		falhas.append("herói continuou andando durante a conversa")
	if Dialogo.ativo:
		falhas.append("diálogo não fechou")

# ---------------------------------------------------------------- hotbar

func _caso_hotbar() -> void:
	GameState.pocoes = 3
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi:
		heroi.hp = GameState.hp_max() * 0.4
	var slot0 := InventoryManager.slot_hotbar(0)
	var usou := InventoryManager.usar_hotbar(0)
	var pocoes_depois := GameState.pocoes
	var em_cd := InventoryManager.cooldowns[0] > 0.0
	var usou_no_cd := InventoryManager.usar_hotbar(0)
	InventoryManager.selecionar_hotbar(2)
	var sel := InventoryManager.hotbar_sel
	var vazio := InventoryManager.usar_hotbar(2)
	relatorio["casos"]["hotbar"] = {
		"tamanho": InventoryManager.HOTBAR_TAM,
		"slot0_nome": str(slot0.get("nome", "")),
		"usou": usou, "pocoes_depois": pocoes_depois, "entrou_em_cooldown": em_cd,
		"bloqueou_durante_cooldown": not usou_no_cd,
		"selecao": sel, "slot_vazio_recusa": not vazio,
	}
	if InventoryManager.HOTBAR_TAM != 3:
		falhas.append("hotbar não tem exatamente três slots")
	if not usou or pocoes_depois != 2:
		falhas.append("usar a poção pela hotbar não consumiu o item")
	if not em_cd or usou_no_cd:
		falhas.append("hotbar não respeita cooldown")
	if sel != 2:
		falhas.append("seleção de slot não funciona")
	if vazio:
		falhas.append("slot vazio deixou usar")

# --------------------------------------------------------------- missões

func _caso_missoes() -> void:
	QuestDB.resetar()
	var estado1 := QuestDB.estado_de(1)
	var pode3_antes := QuestDB.pode_aceitar(3)
	# conclui a 1 pelo caminho normal: 8 ratos + falar com o guarda
	for i in 8:
		EventBus.inimigo_morto.emit(1, 1, Vector3.ZERO, "rato_guerreiro")
	var etapa_apos_matar := int(QuestDB.estados[1]["etapa"])
	QuestDB.reportar_conversa("guarda")
	var estado1_final := QuestDB.estado_de(1)
	var pode3_depois := QuestDB.pode_aceitar(3)
	var recusou := QuestDB.recusar(2)
	relatorio["casos"]["missoes"] = {
		"quest1_inicial": estado1, "etapa_apos_8_ratos": etapa_apos_matar,
		"quest1_final": estado1_final,
		"prereq_bloqueava": not pode3_antes, "prereq_liberou": pode3_depois,
		"recusar_funciona": recusou,
		"objetivo_hud": QuestDB.objetivo_ativo(),
		"previa_recompensa_3": QuestDB.previa_recompensa(3),
	}
	if estado1 != QuestDB.ATIVA:
		falhas.append("missão inicial não começa ativa")
	if etapa_apos_matar != 1:
		falhas.append("8 ratos não avançaram para a etapa 2 (etapa=%d)" % etapa_apos_matar)
	if estado1_final != QuestDB.CONCLUIDA:
		falhas.append("falar com o guarda não concluiu a missão 1")
	if pode3_antes:
		falhas.append("pré-requisito não bloqueou a missão 3")
	if not pode3_depois:
		falhas.append("pré-requisito não liberou a missão 3 após concluir a 1")
	if not recusou:
		falhas.append("recusar missão disponível falhou")

# ------------------------------------------------- escala do cenário gerado

## Toda peça gerada no Neural4D tem de entrar na altura declarada e com os pés
## em y = 0.
##
## DEFEITO QUE ISTO TRAVA: `ModelLib.aabb_local_de` media só a transformação
## local da malha, ignorando nós pais com escala. Funcionava por acidente nos
## GLB do Meshy e quebrou no primeiro GLB do Neural4D com hierarquia — a árvore
## entrou gigante e preta (`tests/provas/floresta/floresta_chao.png`).
func _caso_escala_do_cenario() -> void:
	var medidas := {}
	var erros := 0
	for nome in CenarioLib.PECAS:
		var dados: Array = CenarioLib.PECAS[nome]
		var caminho := "%s/%s" % [CenarioLib.PASTA, dados[0]]
		if not ResourceLoader.exists(caminho):
			medidas[nome] = "ausente"
			continue
		var no := ModelLib.carregar(caminho, float(dados[1]))
		var ab := ModelLib.aabb_local_de(no)
		var alvo := float(dados[1])
		medidas[nome] = {
			"alvo_m": alvo,
			"medido_m": snappedf(ab.size.y, 0.01),
			"base_y": snappedf(ab.position.y, 0.001),
		}
		if absf(ab.size.y - alvo) > alvo * 0.05:
			falhas.append("peça %s entrou com %.2f m, alvo %.2f m"
				% [nome, ab.size.y, alvo])
			erros += 1
		if absf(ab.position.y) > 0.05:
			falhas.append("peça %s não apoia no chão (base y=%.3f)"
				% [nome, ab.position.y])
			erros += 1
		no.free()
	var inventario := CenarioLib.inventario()
	var acess := AcessorioLib.inventario()
	relatorio["casos"]["escala_cenario"] = {
		"pecas": medidas,
		"com_arte": inventario["com_arte"],
		"sem_arte": inventario["sem_arte"],
		"acessorios_com_arte": acess["com_arte"],
		"acessorios_sem_arte": acess["sem_arte"],
		"erros": erros,
	}

# ------------------------------------------ introdução do chefe (§29)

## §29 pede "introdução e câmera controlada". O que se mede aqui não é se está
## bonito — é se a cinemática **devolve o controle**. Cinemática que trava o
## jogador ou fica com a câmera é pior que não ter cinemática.
func _caso_intro_do_chefe() -> void:
	var mundo := get_tree().current_scene
	var heroi: Node3D = null
	for h in get_tree().get_nodes_in_group("heroi"):
		heroi = h
		break
	if heroi == null:
		falhas.append("herói ausente para medir a intro do chefe")
		relatorio["casos"]["intro_chefe"] = {"erro": "heroi ausente"}
		return

	var chefe := Inimigo.new()
	chefe.set_script(load("res://scripts/inimigo.gd"))
	chefe.set("variante", "vharkul")
	mundo.add_child(chefe)
	chefe.global_position = heroi.global_position + Vector3(0, 0, 10)
	var intro := BossIntro.new()
	intro.set_script(load("res://scripts/boss_intro.gd"))
	intro.chefe = chefe
	intro.chave = "intro_teste"
	mundo.add_child(intro)
	await get_tree().create_timer(0.4).timeout

	var reg := {}
	var erros := 0
	# A pergunta certa não é "voltou para o MESMO objeto", é "voltou para a
	# câmera do JOGADOR". Identidade de objeto passava por acidente enquanto a
	# cena de teste tivesse uma câmera própria no topo.
	var cam_heroi: Camera3D = heroi.camera if "camera" in heroi else null
	var cam_antes := get_viewport().get_camera_3d()
	reg["camera_antes"] = str(cam_antes.get_path()) if cam_antes else ""
	reg["camera_do_heroi"] = str(cam_heroi.get_path()) if cam_heroi else ""

	# Dispara por proximidade sozinha, sem ninguém chamar `iniciar()`.
	await get_tree().create_timer(0.4).timeout
	reg["disparou_por_proximidade"] = intro._rodando
	if not intro._rodando:
		falhas.append("intro do chefe não disparou com o herói a 10 m")
		erros += 1

	reg["heroi_travado_durante"] = Dialogo.ativo
	var cam_durante := get_viewport().get_camera_3d()
	reg["camera_durante"] = str(cam_durante.get_path()) if cam_durante else ""
	reg["camera_e_da_intro"] = cam_durante != null and intro.is_ancestor_of(cam_durante)
	if not reg["camera_e_da_intro"]:
		falhas.append("intro não assumiu a câmera (ativa: %s)" % reg["camera_durante"])
		erros += 1
	if not Dialogo.ativo:
		falhas.append("intro não travou o herói: ele podia andar na cinemática")
		erros += 1

	# Espera terminar sozinha e confere a devolução.
	var esperou := 0.0
	while intro._rodando and esperou < 8.0:
		await get_tree().process_frame
		esperou += get_process_delta_time()
	reg["duracao_medida_s"] = snappedf(esperou, 0.1)
	var cam_depois := get_viewport().get_camera_3d()
	reg["camera_depois"] = str(cam_depois.get_path()) if cam_depois else ""
	reg["heroi_livre_depois"] = not Dialogo.ativo
	if intro._rodando:
		falhas.append("intro do chefe não terminou em 8 s")
		erros += 1
	if Dialogo.ativo:
		falhas.append("intro terminou mas deixou o herói travado")
		erros += 1
	if cam_heroi != null and cam_depois != cam_heroi:
		falhas.append("intro não devolveu a câmera ao jogador: ativa=%s, do herói=%s"
			% [reg["camera_depois"], reg["camera_do_heroi"]])
		erros += 1

	# Não repete: a marca fica na partida.
	reg["ja_vista_depois"] = intro.ja_vista()
	if not intro.ja_vista():
		falhas.append("intro do chefe não gravou que já foi vista")
		erros += 1
	var intro2 := BossIntro.new()
	intro2.set_script(load("res://scripts/boss_intro.gd"))
	intro2.chefe = chefe
	intro2.chave = "intro_teste"
	mundo.add_child(intro2)
	await get_tree().create_timer(0.5).timeout
	reg["repetiu"] = intro2._rodando
	if intro2._rodando:
		falhas.append("intro do chefe tocou de novo na mesma partida")
		erros += 1

	intro2.queue_free()
	intro.queue_free()
	chefe.queue_free()
	await get_tree().create_timer(0.2).timeout
	reg["erros"] = erros
	relatorio["casos"]["intro_chefe"] = reg

# ------------------------------------- controle e navegação por foco (§38)

## §38 pedia teste com controle e navegação por teclado nas telas. O mapa de
## entrada era só teclado e mouse, e as telas abriam sem foco — inalcançáveis
## para quem não usa mouse.
func _caso_controle_e_foco() -> void:
	var erros := 0
	var reg := {}

	# 1. Toda ação de jogo tem de ter um botão de controle.
	var sem_joy := []
	for acao in ["pular", "atacar", "esquivar", "interagir", "bloquear",
			"mirar", "pausa", "mapa", "inventario", "habilidades", "codex",
			"pocao", "mover_esq", "mover_dir", "mover_frente", "mover_tras"]:
		var tem := false
		for ev in InputMap.action_get_events(acao):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				tem = true
				break
		if not tem:
			sem_joy.append(acao)
	reg["acoes_sem_controle"] = sem_joy
	if not sem_joy.is_empty():
		falhas.append("ações sem botão de controle: %s" % str(sem_joy))
		erros += 1

	# 2. A câmera tem eixo próprio no analógico direito.
	var cam_ok := true
	for acao in ["cam_esq", "cam_dir", "cam_cima", "cam_baixo"]:
		cam_ok = cam_ok and InputMap.has_action(acao) \
			and InputMap.action_get_events(acao).size() > 0
	reg["camera_no_analogico"] = cam_ok
	if not cam_ok:
		falhas.append("câmera sem eixo no analógico direito")
		erros += 1

	# 3. Toda tela abre com foco num botão utilizável.
	var sem_foco := []
	for nome in ["inventario", "habilidades_tela", "codex_tela", "opcoes",
			"pausa", "quests"]:
		UIManager.abrir(nome)
		await get_tree().process_frame
		await get_tree().process_frame
		var f := get_viewport().gui_get_focus_owner()
		if f == null or (f is Button and (f as Button).disabled):
			sem_foco.append(nome)
		UIManager.fechar_tela(nome)
		await get_tree().process_frame
	reg["telas_sem_foco"] = sem_foco
	if not sem_foco.is_empty():
		falhas.append("telas que abrem sem foco: %s" % str(sem_foco))
		erros += 1

	reg["erros"] = erros
	relatorio["casos"]["controle_e_foco"] = reg

# --------------------------------------- campanha e pós-jogo (§16)

## §16: "campanha estruturada com começo, conflito e objetivo", "conclusão e
## estado pós-jogo" e "progressão de diálogos após eventos e bosses".
##
## O que se mede: o ato é DERIVADO do mundo (não guardado, então não pode
## discordar dele), avança na ordem certa, e destrava linha de diálogo.
func _caso_campanha() -> void:
	var quests_antes := GameState.quests.duplicate(true)
	var kills_antes := GameState.kills.duplicate(true)
	var boss_antes: bool = GameState.boss_derrotado
	GameState.quests = {}
	GameState.kills = {}
	GameState.boss_derrotado = false
	CristaisManager.restaurar_todos()
	var erros := 0
	var reg := {}

	# 1. Começo: partida nova está na Chegada, e o jogador tem um norte escrito.
	reg["ato_inicial"] = Campanha.ato()
	reg["norte_inicial"] = Campanha.norte()
	if Campanha.ato() != Campanha.CHEGADA:
		falhas.append("partida nova não começa na Chegada (ato=%d)" % Campanha.ato())
		erros += 1
	if Campanha.norte().is_empty():
		falhas.append("campanha sem norte no ato inicial")
		erros += 1

	# 2. Conflito: matar o bastante empurra para "A ameaça".
	GameState.kills["rato_guerreiro"] = 8
	reg["ato_apos_kills"] = Campanha.ato()
	if Campanha.ato() != Campanha.AMEACA:
		falhas.append("8 mortes não levaram ao ato Ameaça (ato=%d)" % Campanha.ato())
		erros += 1

	# 3. Conclusão: derrubar o chefe leva ao estado pós-jogo.
	GameState.boss_derrotado = true
	reg["ato_apos_chefe"] = Campanha.ato()
	reg["norte_pos_jogo"] = Campanha.norte()
	if Campanha.ato() != Campanha.DEPOIS:
		falhas.append("chefe morto não levou ao pós-jogo (ato=%d)" % Campanha.ato())
		erros += 1

	# 4. O ato é DERIVADO: não existe campo para o save contradizer. Restaurar o
	#    estado do mundo tem de restaurar o ato, sem ninguém mexer em nada.
	GameState.boss_derrotado = false
	GameState.kills = {}
	reg["ato_apos_restaurar"] = Campanha.ato()
	if Campanha.ato() != Campanha.CHEGADA:
		falhas.append("ato não voltou ao restaurar o mundo: %d" % Campanha.ato())
		erros += 1

	# 5. Progressão de diálogo: linha marcada com `ato_min` some antes e aparece
	#    depois. É o gancho que o §16 pede.
	var se_pos := {"ato_min": Campanha.DEPOIS}
	reg["linha_pos_jogo_antes"] = Dialogo._condicao_ok(se_pos)
	GameState.boss_derrotado = true
	reg["linha_pos_jogo_depois"] = Dialogo._condicao_ok(se_pos)
	if reg["linha_pos_jogo_antes"] or not reg["linha_pos_jogo_depois"]:
		falhas.append("condição `ato_min` não filtra diálogo por evento")
		erros += 1

	# 6. E existem linhas de verdade usando isso no arquivo de diálogo.
	var cru := FileAccess.get_file_as_string("res://dados/dialogos.json")
	reg["linhas_com_ato_min"] = cru.count("ato_min")
	if cru.count("ato_min") < 4:
		falhas.append("só %d linhas de diálogo usam ato_min" % cru.count("ato_min"))
		erros += 1

	GameState.quests = quests_antes
	GameState.kills = kills_antes
	GameState.boss_derrotado = boss_antes
	reg["erros"] = erros
	relatorio["casos"]["campanha"] = reg

# ------------------------------------------- codex e bestiário (§16)

## §16 pede "codex/bestiário ou diário de descobertas" e "explicar Carvalho, os
## cristais e Vharkul dentro do jogo". O que se mede aqui não é se o texto é
## bonito — é se ele **destrava jogando** em vez de nascer lido.
func _caso_codex() -> void:
	Codex.resetar()
	GameState.kills = {}
	var erros := 0
	var reg := {}

	# 1. Nada nasce aberto. Um codex cheio desde o início não conta história.
	reg["abertos_no_inicio"] = Codex.progresso()["abertos"]
	reg["total"] = Codex.progresso()["total"]
	if Codex.progresso()["abertos"] != 0:
		falhas.append("codex nasceu com %d verbetes abertos"
			% Codex.progresso()["abertos"])
		erros += 1
	# Verbete fechado não entrega texto.
	reg["texto_fechado"] = Codex.texto("besta", "goblin")
	if Codex.texto("besta", "goblin") != "":
		falhas.append("codex entregou texto de verbete fechado")
		erros += 1

	# 2. Matar abre. É o gancho de gameplay, não um botão de menu.
	GameState.kills["goblin"] = 1
	EventBus.inimigo_morto.emit(0, 0, Vector3.ZERO, "goblin")
	await get_tree().process_frame
	reg["aberto_apos_morte"] = Codex.aberto("besta", "goblin")
	reg["nivel_1"] = Codex.nivel("besta", "goblin")
	if not Codex.aberto("besta", "goblin"):
		falhas.append("matar goblin não abriu o verbete")
		erros += 1

	# 3. Conviver aprofunda: o verbete cresce com o número de mortes.
	var t1 := Codex.texto("besta", "goblin")
	GameState.kills["goblin"] = Codex.MARCOS[1]
	EventBus.inimigo_morto.emit(0, 0, Vector3.ZERO, "goblin")
	await get_tree().process_frame
	var t2 := Codex.texto("besta", "goblin")
	reg["nivel_2"] = Codex.nivel("besta", "goblin")
	reg["texto_cresceu"] = t2.length() > t1.length()
	if Codex.nivel("besta", "goblin") <= 1:
		falhas.append("verbete não aprofundou com %d mortes" % Codex.MARCOS[1])
		erros += 1
	if t2.length() <= t1.length():
		falhas.append("verbete aprofundou mas o texto não cresceu")
		erros += 1

	# 4. Vharkul, os cristais e Carvalho existem como lore de verdade.
	for chave in [["besta", "vharkul"], ["tema", "cristais"], ["lugar", "vila"]]:
		if not Codex._existe(str(chave[0]), str(chave[1])):
			falhas.append("codex sem verbete de %s" % str(chave[1]))
			erros += 1

	# 5. Save adulterado não abre o codex inteiro nem estoura com id inventado.
	Codex.de_dicionario({"abertos": {"besta|dragao_de_papel": 9, "besta|orc": 99}})
	reg["nivel_orc_apos_save_ruim"] = Codex.nivel("besta", "orc")
	reg["inventado_entrou"] = Codex.aberto("besta", "dragao_de_papel")
	if Codex.nivel("besta", "orc") > Codex.MARCOS.size():
		falhas.append("save deu nível %d, acima do máximo" % Codex.nivel("besta", "orc"))
		erros += 1
	if Codex.aberto("besta", "dragao_de_papel"):
		falhas.append("codex aceitou verbete inventado do save")
		erros += 1

	Codex.resetar()
	GameState.kills = {}
	reg["erros"] = erros
	relatorio["casos"]["codex"] = reg

# ------------------------------- defeitos relatados jogando (2026-08-26)

## Quatro defeitos que o Pai encontrou JOGANDO, não medindo. Cada um vira caso
## para não voltar. Os números "antes" estão em `tests/diag_bugs.json`.
func _caso_bugs_do_pai() -> void:
	var reg := {}
	var erros := 0

	# 1. "fico debaixo do chão": a malha do terreno tem de acompanhar o jogador.
	#    Antes: plano fixo de 900 m com colisão INFINITA — sólido e invisível
	#    além de 450 m.
	reg["terreno_segue_jogador"] = FileAccess.file_exists("res://scripts/floresta.gd") \
		and FileAccess.get_file_as_string("res://scripts/floresta.gd").contains("_seguir_terreno")
	if not reg["terreno_segue_jogador"]:
		falhas.append("terreno voltou a ser plano fixo")
		erros += 1

	# 2. "não consigo ver monstro": a clareira do portal era MAIOR que o raio de
	#    carregamento, então a bolha em volta do jogador nascia vazia.
	var clareira: float = Floresta.CLAREIRA
	var alcance_chunks: float = Floresta.RAIO_CHUNKS * Floresta.CHUNK
	reg["clareira_m"] = clareira
	reg["alcance_de_carregamento_m"] = alcance_chunks
	reg["dist_ver_monstro_m"] = Inimigo.DIST_SIMULACAO_RALA
	if clareira >= alcance_chunks:
		falhas.append("clareira (%.0f m) >= carregamento (%.0f m): bolha vazia"
			% [clareira, alcance_chunks])
		erros += 1
	if Inimigo.DIST_SIMULACAO_RALA <= clareira:
		falhas.append("distância de ver monstro (%.0f m) <= clareira (%.0f m)"
			% [Inimigo.DIST_SIMULACAO_RALA, clareira])
		erros += 1

	# 3. "voz de mulher": cada persona masculina tem de ter VOZ DE REFERÊNCIA
	#    própria — o tom por `pitch_scale` é tempero, não conserto.
	#
	#    `cosette`, a voz padrão do serviço, foi medida em F0 = 181,8 Hz
	#    (feminina). As escolhidas ficam entre 85,9 e 110,9 Hz.
	var vozes := {}
	var sem_voz := 0
	for persona in ["guarda", "ferreiro", "aldeao", "mercador"]:
		var v := str(VozNpc.VOZES.get(persona, ""))
		vozes[persona] = v
		if v == "" or v == "cosette":
			sem_voz += 1
	reg["vozes_por_persona"] = vozes
	reg["endpoint_da_voz"] = VozNpc.endpoint
	if sem_voz > 0:
		falhas.append("%d personas masculinas ainda usam a voz padrão feminina"
			% sem_voz)
		erros += 1
	# A porta 8000 do texto antigo estava morta: o jogo nunca gerou voz nenhuma.
	if VozNpc.endpoint.ends_with(":8000"):
		falhas.append("VozNpc aponta para a porta 8000, que está morta")
		erros += 1
	# A chave do cache TEM de mudar quando a voz muda, senão o áudio antigo
	# (feminino) continua sendo encontrado e tocado.
	var k_javert := VozNpc.chave("guarda", "olá")
	var k_aldeao := VozNpc.chave("aldeao", "olá")
	reg["chave_muda_com_a_voz"] = k_javert != k_aldeao
	if k_javert == k_aldeao:
		falhas.append("chave do cache de voz ignora a voz de referência")
		erros += 1

	# 4. "não consigo atacar as árvores": golpe tem de derrubar, e o machado tem
	#    de derrubar em menos golpes que a espada.
	var r := Recurso.new()
	r.set_script(load("res://scripts/recurso.gd"))
	get_tree().current_scene.add_child(r)
	r.configurar("arvore", Node3D.new(), "teste_golpe_%d" % Time.get_ticks_msec())
	Maestria.familia_atual = "espada"
	var com_espada: int = r.golpes_necessarios()
	Maestria.familia_atual = "machado"
	var com_machado: int = r.golpes_necessarios()
	Maestria.familia_atual = "espada"
	reg["golpes_com_espada"] = com_espada
	reg["golpes_com_machado"] = com_machado
	reg["tem_receber_golpe"] = r.has_method("receber_golpe")
	if not r.has_method("receber_golpe"):
		falhas.append("árvore não responde a golpe")
		erros += 1
	if com_machado >= com_espada:
		falhas.append("machado não derruba árvore mais rápido (%d contra %d)"
			% [com_machado, com_espada])
		erros += 1
	# derruba de fato
	var caiu := false
	for _i in 12:
		if r.colhendo or r._ja_colhido():
			caiu = true
			break
		r.receber_golpe()
	reg["derrubou_com_golpes"] = caiu
	if not caiu:
		falhas.append("árvore não caiu depois de 12 golpes")
		erros += 1
	r.queue_free()
	await get_tree().create_timer(0.2).timeout

	# 5. Vaca com rig de criatura (§7): antes era malha estática.
	var vaca: Node = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if is_instance_valid(n) and str(n.tipo) == "vaca":
			vaca = n
			break
	if vaca != null:
		reg["vaca_asset"] = str(vaca.source_model_path)
		reg["vaca_tem_esqueleto"] = vaca._modelo != null \
			and vaca._modelo.find_child("Skeleton3D", true, false) != null
		reg["vaca_tem_maquina"] = vaca.anim != null
		reg["vaca_estado"] = vaca.anim.estado_atual() if vaca.anim else ""
		var ab := AABB()
		var primeiro := true
		for mi in vaca._modelo.find_children("*", "MeshInstance3D", true, false):
			var a2: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			ab = a2 if primeiro else ab.merge(a2)
			primeiro = false
		reg["vaca_tamanho_m"] = str(ab.size.snapped(Vector3.ONE * 0.01))
		reg["vaca_base_y"] = snappedf(ab.position.y, 0.01)
		# Vaca de verdade: ~1,4 m de cernelha, ~2,4 m de comprimento.
		if ab.size.y < 0.9 or ab.size.y > 2.2:
			falhas.append("vaca com %.2f m de altura" % ab.size.y)
			erros += 1
		if not reg["vaca_tem_esqueleto"]:
			falhas.append("vaca continua sendo malha estática")
			erros += 1
		if not reg["vaca_tem_maquina"]:
			falhas.append("vaca tem esqueleto mas nenhuma máquina de animação")
			erros += 1
	else:
		reg["vaca_asset"] = "vaca ausente da cena"

	reg["erros"] = erros
	relatorio["casos"]["bugs_do_pai"] = reg

# --------------------------------------------------- rede do mundo (§19)

## §19: estradas, rios, cidades adicionais e "pontos de interesse com regras de
## distância". O que se mede aqui é o que não dá para ver numa captura:
## determinismo, continuidade na emenda e distância mínima garantida.
func _caso_rede_do_mundo() -> void:
	var seed_m: int = GameState.seed_mundo
	var tam := 40.0
	var erros := 0
	var reg := {"seed": seed_m}

	print("[rede] passo 1 determinismo"); var _t0 := Time.get_ticks_msec()
	# 1. Determinismo: a mesma coordenada dá o mesmo resultado sempre. Sem isso
	#    o mundo "muda" ao voltar no mesmo lugar, que é o teste de retorno.
	var iguais := true
	for i in 500:
		var x := float(i) * 7.3 - 1200.0
		var z := float(i) * -3.1 + 400.0
		if not is_equal_approx(RedeMundo.dist_rio(x, z, seed_m),
				RedeMundo.dist_rio(x, z, seed_m)):
			iguais = false
			break
	reg["determinismo"] = iguais
	if not iguais:
		falhas.append("rede do mundo não é determinística")
		erros += 1

	print("[rede] passo 1 ok em ", Time.get_ticks_msec() - _t0, " ms; passo 2 emenda")
	_t0 = Time.get_ticks_msec()
	# 2. Continuidade na emenda: dois pontos a 1 cm de distância, um de cada
	#    lado da borda do chunk, não podem dar respostas muito diferentes.
	#    É este teste que derruba "ruído por chunk", que dava rio picado.
	var pior_salto := 0.0
	for i in 200:
		var borda := tam * float(i - 100)
		var a1 := RedeMundo.dist_rio(borda - 0.005, 33.0, seed_m)
		var a2 := RedeMundo.dist_rio(borda + 0.005, 33.0, seed_m)
		pior_salto = maxf(pior_salto, absf(a1 - a2))
	reg["pior_salto_na_emenda_m"] = snappedf(pior_salto, 0.001)
	if pior_salto > 0.05:
		falhas.append("rio salta %.3f m na emenda do chunk" % pior_salto)
		erros += 1

	print("[rede] passo 2 ok em ", Time.get_ticks_msec() - _t0, " ms; passo 3 distancia")
	_t0 = Time.get_ticks_msec()
	# 3. Distância mínima entre pontos de interesse, por construção.
	var centros := []
	for cx in range(-20, 21):
		for cz in range(-20, 21):
			var c := Vector2i(cx, cz)
			if RedeMundo.tem_assentamento(c, seed_m):
				centros.append(RedeMundo.centro_assentamento(c, tam, seed_m))
	var min_dist := 1e9
	for i in range(centros.size()):
		for j in range(i + 1, centros.size()):
			min_dist = minf(min_dist, centros[i].distance_to(centros[j]))
	reg["assentamentos_no_raio_20"] = centros.size()
	reg["menor_distancia_m"] = snappedf(min_dist, 0.1) if centros.size() > 1 else -1.0
	if centros.size() < 4:
		falhas.append("mundo gerou só %d assentamentos em 41x41 chunks"
			% centros.size())
		erros += 1
	if centros.size() > 1 and min_dist < tam * RedeMundo.PASSO_ASSENTAMENTO * 0.5:
		falhas.append("dois assentamentos a %.1f m — regra de distância furou"
			% min_dist)
		erros += 1

	print("[rede] passo 3 ok em ", Time.get_ticks_msec() - _t0, " ms; passo 4 conflito")
	_t0 = Time.get_ticks_msec()
	# 4. Assentamento e ruína nunca ocupam a mesma célula.
	var conflito := 0
	for cx in range(-20, 21, RedeMundo.PASSO_ASSENTAMENTO):
		for cz in range(-20, 21, RedeMundo.PASSO_ASSENTAMENTO):
			var c := Vector2i(cx, cz)
			if RedeMundo.tem_assentamento(c, seed_m) and RedeMundo.tem_ruina(c, seed_m):
				conflito += 1
	reg["conflitos_povoado_ruina"] = conflito
	if conflito > 0:
		falhas.append("%d células com povoado E ruína" % conflito)
		erros += 1

	print("[rede] passo 4 ok em ", Time.get_ticks_msec() - _t0, " ms; passo 5 vila")
	_t0 = Time.get_ticks_msec()
	# 5. Nada de povoado colado na vila inicial.
	var perto := 0
	for c3 in centros:
		if Vector2(c3.x, c3.z).length() < tam * RedeMundo.MIN_CHUNKS_DA_VILA:
			perto += 1
	reg["povoados_colados_na_vila"] = perto
	if perto > 0:
		falhas.append("%d povoados dentro da distância mínima da vila" % perto)
		erros += 1

	print("[rede] passo 5 ok em ", Time.get_ticks_msec() - _t0, " ms; passo 6 pontes")
	_t0 = Time.get_ticks_msec()
	# 6. Toda estrada que cruza rio tem ponte prevista, e ninguém spawna na água.
	var estrada_na_agua := 0
	var com_ponte := 0
	for i in 4000:
		var x := float((i * 37) % 2400) - 1200.0
		var z := float((i * 61) % 2400) - 1200.0
		if RedeMundo.em_estrada(x, z, tam, seed_m) and RedeMundo.em_rio(x, z, seed_m):
			estrada_na_agua += 1
			if RedeMundo.precisa_ponte(x, z, tam, seed_m):
				com_ponte += 1
		if RedeMundo.lugar_bom(x, z, tam, seed_m) and RedeMundo.em_rio(x, z, seed_m):
			falhas.append("`lugar_bom` aprovou ponto dentro do rio")
			erros += 1
			break
	reg["cruzamentos_estrada_rio"] = estrada_na_agua
	reg["cruzamentos_com_ponte"] = com_ponte
	if estrada_na_agua > 0 and com_ponte != estrada_na_agua:
		falhas.append("%d cruzamentos sem ponte prevista"
			% (estrada_na_agua - com_ponte))
		erros += 1

	print("[rede] passo 6 ok em ", Time.get_ticks_msec() - _t0, " ms")
	reg["erros"] = erros
	relatorio["casos"]["rede_do_mundo"] = reg

# ------------------------------------------------ progressão por arma (§13)

## §13: "progressão por arma/classe". Prova de que trocar de família muda o
## combate de verdade — alcance, arco, cadência e dano — e não só um número.
func _caso_maestria_de_arma() -> void:
	var heroi: Node = null
	for h in get_tree().get_nodes_in_group("heroi"):
		heroi = h
		break
	if heroi == null:
		falhas.append("herói não encontrado para medir maestria")
		relatorio["casos"]["maestria_arma"] = {"erro": "heroi ausente"}
		return
	Maestria.resetar()
	var erros := 0
	var reg := {"familias": {}}

	for familia in Maestria.FAMILIAS:
		Maestria.familia_atual = familia
		reg["familias"][familia] = {
			"alcance_m": snappedf(heroi._alcance_arma(), 0.01),
			"arco_cos": snappedf(heroi._arco_arma(), 0.01),
			"cadencia": snappedf(heroi._cadencia_arma(), 0.01),
			"dano_mult": Maestria.perfil()["dano_mult"],
		}
	var f: Dictionary = reg["familias"]
	# Lança alcança mais que espada; machado bate mais e é mais lento.
	if float(f["lanca"]["alcance_m"]) <= float(f["espada"]["alcance_m"]):
		falhas.append("lança não alcança mais que espada")
		erros += 1
	if float(f["machado"]["dano_mult"]) <= float(f["espada"]["dano_mult"]):
		falhas.append("machado não bate mais forte que espada")
		erros += 1
	if float(f["machado"]["cadencia"]) <= float(f["espada"]["cadencia"]):
		falhas.append("machado não é mais lento que espada")
		erros += 1
	# Arco: o machado varre mais largo (cosseno menor), a lança é estreita.
	if float(f["machado"]["arco_cos"]) >= float(f["lanca"]["arco_cos"]):
		falhas.append("arco do machado não é mais largo que o da lança")
		erros += 1

	# Faixas: o passivo só liga em Veterano.
	Maestria.familia_atual = "espada"
	reg["faixa_zero"] = Maestria.nome_faixa()
	reg["passivo_em_zero"] = Maestria.passivo_ativo()
	if Maestria.passivo_ativo():
		falhas.append("passivo de arma ligado já no Aprendiz")
		erros += 1
	Maestria.uso["espada"] = Maestria.FAIXAS[2]
	reg["faixa_veterano"] = Maestria.nome_faixa()
	reg["passivo_em_veterano"] = Maestria.passivo_ativo()
	reg["passos_combo_veterano"] = heroi._passos_combo()
	if not Maestria.passivo_ativo():
		falhas.append("passivo não ligou em Veterano")
		erros += 1
	if heroi._passos_combo() != heroi.COMBO.size() + 1:
		falhas.append("combo extra da espada não chegou ao combate: %d passos"
			% heroi._passos_combo())
		erros += 1

	# Família do item é determinística: o mesmo id não muda de arma.
	var it := {"tipo": "arma", "id": 7}
	reg["familia_do_item_7"] = Maestria.familia_do_item(it)
	if Maestria.familia_do_item(it) != Maestria.familia_do_item(it):
		falhas.append("família do item não é determinística")
		erros += 1

	# Save adulterado não vira maestria infinita nem família inexistente.
	Maestria.de_dicionario({"uso": {"espada": -50, "dragao": 999}, "atual": "bazuca"})
	reg["uso_apos_save_ruim"] = Maestria.uso["espada"]
	reg["familia_apos_save_ruim"] = Maestria.familia_atual
	if Maestria.uso["espada"] != 0 or Maestria.familia_atual != "espada":
		falhas.append("save adulterado passou pela maestria")
		erros += 1

	Maestria.resetar()
	reg["erros"] = erros
	relatorio["casos"]["maestria_arma"] = reg

# ------------------------------------------------------------ loot e pity (§13)

## §13: "curva de raridade e pity/garantia quando necessário" e "proteção contra
## repetição excessiva". Estatística não se confere no olho: aqui a seca máxima
## é medida em 4 000 sorteios.
func _caso_loot_pity() -> void:
	ItemDB.resetar_pity()
	var contagem := [0, 0, 0, 0]
	var seca_atual_raro := 0
	var seca_atual_epico := 0
	var pior_seca_raro := 0
	var pior_seca_epico := 0
	var invalidos := 0
	const N := 4000
	for _i in N:
		var r := ItemDB.sortear_raridade()
		if r < 0 or r >= ItemDB.RARIDADES.size():
			invalidos += 1
			continue
		contagem[r] += 1
		seca_atual_raro = 0 if r >= 1 else seca_atual_raro + 1
		seca_atual_epico = 0 if r >= 2 else seca_atual_epico + 1
		pior_seca_raro = maxi(pior_seca_raro, seca_atual_raro)
		pior_seca_epico = maxi(pior_seca_epico, seca_atual_epico)
	var reg := {
		"sorteios": N,
		"por_raridade": contagem,
		"pior_seca_sem_raro": pior_seca_raro,
		"pior_seca_sem_epico": pior_seca_epico,
		"teto_seca_raro": ItemDB.SECA_RARO,
		"teto_seca_epico": ItemDB.SECA_EPICO,
		"raridades_invalidas": invalidos,
	}
	var erros := 0
	if invalidos > 0:
		falhas.append("%d sorteios devolveram raridade inválida" % invalidos)
		erros += 1
	if pior_seca_raro >= ItemDB.SECA_RARO:
		falhas.append("seca sem Raro chegou a %d, teto é %d"
			% [pior_seca_raro, ItemDB.SECA_RARO])
		erros += 1
	if pior_seca_epico >= ItemDB.SECA_EPICO:
		falhas.append("seca sem Épico chegou a %d, teto é %d"
			% [pior_seca_epico, ItemDB.SECA_EPICO])
		erros += 1
	# Pity não pode inverter a curva: Comum ainda tem de ser o mais frequente.
	if contagem[0] <= contagem[1]:
		falhas.append("pity inverteu a curva: Comum %d, Raro %d"
			% [contagem[0], contagem[1]])
		erros += 1
	# E um item gerado tem de sair completo, sem campo faltando.
	var item := ItemDB.gerar_item("espada")
	reg["item_exemplo"] = item.keys()
	for chave in ["id", "tipo", "raridade", "nome"]:
		if not item.has(chave):
			falhas.append("item gerado sem a chave '%s'" % chave)
			erros += 1
	# --- região e horário mudam o resultado, e não só na teoria ---
	var hora_antes := RelogioMundo.hora
	RelogioMundo.definir_hora(13.0)
	var dia := {"soma": 0, "ruinas": 0}
	for _i in 1200:
		dia["soma"] += ItemDB.sortear_raridade_contextual("campo")
		dia["ruinas"] += ItemDB.sortear_raridade_contextual("ruinas")
	RelogioMundo.definir_hora(2.0)
	var noite := 0
	for _i in 1200:
		noite += ItemDB.sortear_raridade_contextual("campo")
	RelogioMundo.definir_hora(hora_antes)
	reg["raridade_media_campo_dia"] = snappedf(float(dia["soma"]) / 1200.0, 0.01)
	reg["raridade_media_ruinas_dia"] = snappedf(float(dia["ruinas"]) / 1200.0, 0.01)
	reg["raridade_media_campo_noite"] = snappedf(float(noite) / 1200.0, 0.01)
	if reg["raridade_media_ruinas_dia"] <= reg["raridade_media_campo_dia"]:
		falhas.append("ruínas não pagam melhor que campo")
		erros += 1
	if reg["raridade_media_campo_noite"] <= reg["raridade_media_campo_dia"]:
		falhas.append("noite não paga melhor que dia")
		erros += 1

	# Tipo favorito da região tem de aparecer mais, sem excluir os outros.
	var contagem_tipo := {}
	for _i in 2000:
		var t := ItemDB.sortear_tipo("montanha")
		contagem_tipo[t] = int(contagem_tipo.get(t, 0)) + 1
	reg["tipos_na_montanha"] = contagem_tipo
	if contagem_tipo.size() < 4:
		falhas.append("região excluiu tipos de item: só %d apareceram"
			% contagem_tipo.size())
		erros += 1
	if int(contagem_tipo.get("elmo", 0)) <= int(contagem_tipo.get("arma", 0)):
		falhas.append("favorito da montanha não inclinou o sorteio")
		erros += 1

	reg["erros"] = erros
	relatorio["casos"]["loot_pity"] = reg

# ------------------------------------------------ árvore de habilidades (§13)

## §13 pede "decisões reais, não só números subindo". A decisão só é real se
## comprar tudo for impossível e se o ápice trancar os outros. As duas coisas
## são medidas aqui, não afirmadas na documentação.
func _caso_habilidades() -> void:
	Habilidades.resetar()
	var nivel_antes := GameState.nivel
	var erros := 0
	var reg := {}

	# 1. Orçamento fechado: no nível 30 os pontos têm de ser MENORES que o custo
	#    da árvore inteira. Se um dia alguém afrouxar a curva, isto quebra.
	GameState.nivel = 30
	reg["pontos_no_nivel_30"] = Habilidades.pontos_totais()
	reg["custo_da_arvore"] = Habilidades.custo_total_arvore()
	if Habilidades.pontos_totais() >= Habilidades.custo_total_arvore():
		falhas.append("no nível 30 dá para comprar a árvore inteira (%d pts para %d de custo)"
			% [Habilidades.pontos_totais(), Habilidades.custo_total_arvore()])
		erros += 1

	# 2. Pré-requisito: nó de meio de ramo não entra sem o anterior.
	reg["lam_2_sem_lam_1"] = Habilidades.motivo_bloqueio("lam_2")
	if Habilidades.pode_comprar("lam_2"):
		falhas.append("lam_2 comprado sem o pré-requisito lam_1")
		erros += 1

	# 3. Nível mínimo.
	GameState.nivel = 2
	reg["lam_apice_no_nivel_2"] = Habilidades.motivo_bloqueio("lam_apice")
	if Habilidades.motivo_bloqueio("lam_apice") == "":
		falhas.append("ápice liberado no nível 2")
		erros += 1

	# 4. Ápice exclusivo: comprar um tranca os outros dois.
	GameState.nivel = 30
	for id in ["lam_1", "lam_2", "lam_3", "lam_apice"]:
		if not Habilidades.comprar(id):
			falhas.append("não comprou %s com nível 30 e pontos sobrando" % id)
			erros += 1
	reg["apice"] = Habilidades.apice
	# Para provar a EXCLUSIVIDADE é preciso zerar o pré-requisito primeiro:
	# com `gua_3` faltando, a mensagem seria "exige Leitura" e o teste passaria
	# por engano, medindo a coisa errada.
	for id in ["gua_1", "gua_2", "gua_3"]:
		Habilidades.comprados[id] = true
	reg["gua_apice_bloqueado"] = Habilidades.motivo_bloqueio("gua_apice")
	reg["tri_apice_bloqueado"] = Habilidades.motivo_bloqueio("tri_apice")
	if not str(reg["gua_apice_bloqueado"]).begins_with("ápice já escolhido"):
		falhas.append("segundo ápice não foi trancado: %s"
			% str(reg["gua_apice_bloqueado"]))
		erros += 1
	for id in ["gua_1", "gua_2", "gua_3"]:
		Habilidades.comprados.erase(id)
	if Habilidades.apice != "lam_apice":
		falhas.append("ápice não registrado: %s" % Habilidades.apice)
		erros += 1

	# 5. Efeito chega na fórmula do jogo, não fica só na tabela.
	reg["bonus_dano_pct"] = Habilidades.bonus("dano_pct")
	if not is_equal_approx(Habilidades.bonus("dano_pct"), 0.08):
		falhas.append("bônus de dano não somou: %f" % Habilidades.bonus("dano_pct"))
		erros += 1

	# 6. Respec devolve pontos comuns e MANTÉM o ápice.
	GameState.ouro = 9999
	var gastos_antes := Habilidades.pontos_gastos
	Habilidades.respec()
	reg["gastos_antes_respec"] = gastos_antes
	reg["gastos_apos_respec"] = Habilidades.pontos_gastos
	reg["apice_apos_respec"] = Habilidades.apice
	if Habilidades.apice != "lam_apice":
		falhas.append("respec devolveu o ápice — a decisão deixaria de doer")
		erros += 1
	if Habilidades.comprados.has("lam_1"):
		falhas.append("respec não devolveu os nós comuns")
		erros += 1

	# 7. Save adulterado não vira ponto infinito: o gasto é recalculado.
	Habilidades.de_dicionario({"comprados": ["lam_1", "gua_1"], "apice": "",
		"gastos": -999})
	reg["gastos_de_save_adulterado"] = Habilidades.pontos_gastos
	if Habilidades.pontos_gastos != 2:
		falhas.append("gasto lido do save em vez de recalculado: %d"
			% Habilidades.pontos_gastos)
		erros += 1

	# 8. Save v2 (sem a chave) entra sem nó e sem estourar.
	Habilidades.de_dicionario({})
	reg["apos_save_v2"] = Habilidades.comprados.size()
	if Habilidades.comprados.size() != 0:
		falhas.append("save sem a chave de habilidades não entrou limpo")
		erros += 1

	GameState.nivel = nivel_antes
	Habilidades.resetar()
	reg["erros"] = erros
	relatorio["casos"]["habilidades"] = reg

# -------------------------------------------------------- guarda e aparo (§12)

## O ramo Guarda promete aparo e contragolpe. Nó que não muda nada no jogo é
## propaganda; aqui o efeito é medido no HP do herói.
func _caso_guarda_e_aparo() -> void:
	var mundo := get_tree().current_scene
	var heroi := mundo.find_child("Heroi", true, false)
	if heroi == null:
		for h in get_tree().get_nodes_in_group("heroi"):
			heroi = h
			break
	if heroi == null:
		falhas.append("herói não encontrado para medir guarda")
		relatorio["casos"]["guarda_aparo"] = {"erro": "heroi ausente"}
		return
	Habilidades.resetar()
	var erros := 0
	var reg := {}

	# 1. Sem guarda: o dano entra inteiro (menos a redução de equipamento).
	heroi.hp = float(GameState.hp_max())
	heroi._guarda = false
	heroi._invulneravel = 0.0
	var antes: float = heroi.hp
	heroi.receber_dano(40)
	var sem_guarda: float = antes - heroi.hp
	reg["dano_sem_guarda"] = snappedf(sem_guarda, 0.1)

	# 2. Guarda velha (fora da janela de aparo): reduz, não anula.
	heroi.hp = float(GameState.hp_max())
	heroi._invulneravel = 0.0
	heroi._guarda = true
	heroi._t_guarda = 5.0
	antes = heroi.hp
	heroi.receber_dano(40)
	var com_guarda: float = antes - heroi.hp
	reg["dano_com_guarda"] = snappedf(com_guarda, 0.1)
	if com_guarda >= sem_guarda:
		falhas.append("guarda não reduziu dano (%.1f contra %.1f)"
			% [com_guarda, sem_guarda])
		erros += 1
	if com_guarda <= 0.0:
		falhas.append("guarda comum anulou o dano — isso é papel do aparo")
		erros += 1

	# 3. Aparo (dentro da janela): dano zero.
	heroi.hp = float(GameState.hp_max())
	heroi._invulneravel = 0.0
	heroi._guarda = true
	heroi._t_guarda = 0.05
	antes = heroi.hp
	heroi.receber_dano(40)
	var com_aparo: float = antes - heroi.hp
	reg["dano_com_aparo"] = snappedf(com_aparo, 0.1)
	if com_aparo != 0.0:
		falhas.append("aparo deixou passar %.1f de dano" % com_aparo)
		erros += 1

	# 4. "Leitura" alarga a janela: o que era tarde passa a ser aparo.
	heroi._guarda = true
	heroi._t_guarda = Heroi.JANELA_APARO * 1.2
	reg["aparo_sem_leitura_em_1_2x"] = heroi._aparando()
	Habilidades.comprados["gua_3"] = true
	reg["aparo_com_leitura_em_1_2x"] = heroi._aparando()
	if heroi._aparando() == false or reg["aparo_sem_leitura_em_1_2x"] == true:
		falhas.append("nó Leitura não alargou a janela de aparo")
		erros += 1

	heroi._guarda = false
	heroi._t_guarda = 0.0
	heroi.hp = float(GameState.hp_max())
	Habilidades.resetar()
	reg["erros"] = erros
	relatorio["casos"]["guarda_aparo"] = reg

# ----------------------------------------------------- fases do chefe (§29)

## §29: "fases de combate". Um chefe que luta igual do começo ao fim é saco de
## HP. Aqui a virada é medida por efeito observável: a fase sobe, o sinal sai
## com o número certo, a velocidade efetiva muda e o rugido trava a ação.
##
## Armadilha desta bateria: `receber_dano` chama `_morrer()` antes de qualquer
## coisa quando o HP zera, então o dano é sempre aplicado em fatias que deixam
## o chefe vivo.
func _caso_fases_do_chefe() -> void:
	var mundo := get_tree().current_scene
	var chefe := Inimigo.new()
	chefe.set_script(load("res://scripts/inimigo.gd"))
	chefe.set("variante", "vharkul")
	mundo.add_child(chefe)
	chefe.global_position = Vector3(0, 2, 40)
	await get_tree().create_timer(0.6).timeout

	var sinais: Array = []
	var cb := func(nome: String, fase: int, total: int):
		sinais.append({"nome": nome, "fase": fase, "total": total})
	EventBus.boss_fase.connect(cb)

	var registro := {
		"variante": "vharkul",
		"hp_max": snappedf(chefe.hp_max, 0.1),
		"fase_inicial": chefe._fase,
		"viradas": [],
	}
	var erros := 0
	if chefe._fase != 1:
		falhas.append("chefe nasceu fora da fase 1 (fase=%d)" % chefe._fase)
		erros += 1

	# Fatia até 60% -> fase 2. Depois até 25% -> fase 3.
	for alvo in [0.60, 0.25]:
		var quanto := int(chefe.hp - chefe.hp_max * alvo)
		if quanto > 0:
			chefe.receber_dano(quanto)
		await get_tree().create_timer(0.15).timeout
		registro["viradas"].append({
			"hp_restante_pct": snappedf(chefe.hp / chefe.hp_max * 100.0, 0.1),
			"fase": chefe._fase,
			"rugindo": chefe._rugido > 0.0,
			"mult_vel": snappedf(chefe._fase_mult_vel(), 0.01),
			"mult_dano": snappedf(chefe._fase_mult_dano(), 0.01),
		})
		if chefe._rugido <= 0.0:
			falhas.append("virada de fase sem janela de rugido em %.0f%%" % (alvo * 100.0))
			erros += 1
		await get_tree().create_timer(1.3).timeout

	registro["trilha_na_fase_3"] = AudioManager.trilha_atual
	registro["fase_final"] = chefe._fase
	registro["sinais"] = sinais
	registro["mult_vel_final"] = snappedf(chefe._fase_mult_vel(), 0.01)
	registro["mult_dano_final"] = snappedf(chefe._fase_mult_dano(), 0.01)
	registro["aviso_apagado_apos_rugido"] = not chefe._aviso.visible

	if chefe._fase != 3:
		falhas.append("chefe a 25%% de HP ficou na fase %d, esperado 3" % chefe._fase)
		erros += 1
	if sinais.size() != 2:
		falhas.append("boss_fase emitido %d vez(es), esperado 2" % sinais.size())
		erros += 1
	if chefe._fase_mult_vel() <= 1.0 or chefe._fase_mult_dano() <= 1.0:
		falhas.append("fase 3 não alterou ritmo nem dano do chefe")
		erros += 1
	# Não regride: curar o chefe não devolve a fase.
	chefe.hp = chefe.hp_max
	chefe._checar_fase()
	registro["fase_apos_cura"] = chefe._fase
	if chefe._fase != 3:
		falhas.append("fase do chefe regrediu ao curar")
		erros += 1
	if registro["trilha_na_fase_3"] != "chefe_final":
		falhas.append("trilha na fase 3 era '%s', esperado 'chefe_final'"
			% registro["trilha_na_fase_3"])
		erros += 1
	# `boss_encerrado` tem de limpar as TRÊS camadas, não só a base.
	EventBus.boss_encerrado.emit()
	await get_tree().create_timer(0.1).timeout
	registro["trilha_apos_encerrar"] = AudioManager.trilha_atual
	if str(AudioManager.trilha_atual).begins_with("chefe"):
		falhas.append("trilha de chefe sobrou apos boss_encerrado: %s"
			% AudioManager.trilha_atual)
		erros += 1

	registro["erros"] = erros
	relatorio["casos"]["fases_chefe"] = registro
	EventBus.boss_fase.disconnect(cb)
	chefe.queue_free()
	await get_tree().create_timer(0.2).timeout

# -------------------------------------------------- coleta e venda (§7.6)

## Ordem do Pai, 2026-08-26: árvore tem de ser colhida na floresta e vendida na
## cidade. Aqui o ciclo inteiro é medido: colher, persistir, e virar ouro.
func _caso_coleta_e_venda() -> void:
	var cena := get_tree().current_scene
	var heroi = get_tree().get_first_node_in_group("heroi")
	if cena == null or heroi == null:
		falhas.append("sem cena/herói para o teste de coleta")
		return
	MundoPersistente.nova(777)
	var madeira_antes := ReceitaDB.contar_material("madeira")

	var arvore := Recurso.new()
	arvore.set_script(load("res://scripts/recurso.gd"))
	cena.add_child(arvore)
	arvore.global_position = heroi.global_position + Vector3(2.0, 0, 0)
	var visual := VilaArte.arvore(RandomNumberGenerator.new(), 1.0)
	arvore.add_child(visual)
	arvore.configurar("arvore", visual, "teste_arvore_1")
	await get_tree().create_timer(0.3).timeout

	var interagivel := arvore.is_in_group("interagivel")
	arvore.interagir()
	await get_tree().create_timer(2.2).timeout
	var madeira_depois := ReceitaDB.contar_material("madeira")
	var persistiu := MundoPersistente.recurso_coletado("teste_arvore_1")
	var virou_marca := not arvore.is_in_group("interagivel")
	var tem_toco := arvore.find_child("Toco", true, false) != null

	# não renasce: um recurso novo com a mesma chave já nasce colhido
	var repetida := Recurso.new()
	repetida.set_script(load("res://scripts/recurso.gd"))
	cena.add_child(repetida)
	repetida.global_position = heroi.global_position + Vector3(4.0, 0, 0)
	repetida.configurar("arvore", null, "teste_arvore_1")
	await get_tree().process_frame
	var nao_renasceu := not repetida.is_in_group("interagivel")

	# venda
	var ouro_antes := GameState.ouro
	var qtd := ReceitaDB.contar_material("madeira")
	var preco := ReceitaDB.preco_material("madeira")
	var vendeu := ReceitaDB.gastar_material("madeira", qtd)
	if vendeu:
		GameState.ganhar_ouro(qtd * preco)
	var ganho := GameState.ouro - ouro_antes

	relatorio["casos"]["coleta_e_venda"] = {
		"era_interagivel": interagivel,
		"madeira_antes": madeira_antes,
		"madeira_depois": madeira_depois,
		"persistiu_no_mundo": persistiu,
		"virou_marca": virou_marca,
		"deixou_toco": tem_toco,
		"nao_renasce": nao_renasceu,
		"preco_unitario": preco,
		"ouro_ganho": ganho,
		"receita_de_madeira_descoberta": ReceitaDB.conhecida("arco_teixo"),
	}
	if not interagivel:
		falhas.append("a árvore não entrou como interagível")
	if madeira_depois <= madeira_antes:
		falhas.append("colher a árvore não entregou madeira")
	if not persistiu:
		falhas.append("a árvore colhida não persistiu no mundo")
	if not virou_marca or not tem_toco:
		falhas.append("a árvore colhida não virou toco")
	if not nao_renasceu:
		falhas.append("a árvore renasceu ao recriar o chunk")
	if ganho <= 0:
		falhas.append("vender madeira não deu ouro")
	if not ReceitaDB.conhecida("arco_teixo"):
		falhas.append("colher madeira não descobriu a receita ligada a ela")
	repetida.queue_free()
	arvore.queue_free()

# ------------------------------------------------------------------ save

func _caso_save() -> void:
	RelogioMundo.definir_hora(21.5)
	RelogioMundo.dia = 4
	# Estado conhecido antes de medir: 100 - 55 = 45, e não "o que sobrou".
	CristaisManager.restaurar_todos()
	CristaisManager.danificar(1, 55.0)
	Exploracao.visitar(Vector3(60, 0, -40))
	MundoPersistente.abrir_bau("bau_teste")
	MundoPersistente.registrar_boss("vharkul", "floresta")
	GameState.ouro = 777
	InventoryManager.definir_hotbar(1, -1)
	var hordas_antes := MundoPersistente.hordas_ativas().size()
	var celulas_antes := Exploracao.total_descoberto()
	var integridade_antes: float = CristaisManager.integridades[1]
	var quests_antes := QuestDB.estados.duplicate(true)

	var ok_salvar := SaveManager.salvar(0)
	# Estraga tudo em memória para provar que o load é quem restaura.
	RelogioMundo.definir_hora(6.0)
	RelogioMundo.dia = 1
	CristaisManager.restaurar_todos()
	Exploracao.resetar()
	MundoPersistente.nova(999)
	GameState.ouro = 0
	QuestDB.resetar()

	var ok_carregar := SaveManager.carregar(0)
	var resumo := SaveManager.resumo(0)
	relatorio["casos"]["save"] = {
		"versao": SaveManager.VERSAO,
		"salvou": ok_salvar, "carregou": ok_carregar,
		"hora": snappedf(RelogioMundo.hora, 0.01), "dia": RelogioMundo.dia,
		"integridade_cristal_1": snappedf(CristaisManager.integridades[1], 0.01),
		"celulas": Exploracao.total_descoberto(),
		"bau_lembrado": MundoPersistente.bau_aberto("bau_teste"),
		"boss_lembrado": MundoPersistente.boss_derrotado("vharkul", "floresta"),
		"ouro": GameState.ouro,
		"hordas": MundoPersistente.hordas_ativas().size(),
		"quests_iguais": QuestDB.estados == quests_antes,
		"resumo_slot": resumo,
	}
	if not ok_salvar or not ok_carregar:
		falhas.append("salvar/carregar falhou")
	if absf(RelogioMundo.hora - 21.5) > 0.05 or RelogioMundo.dia != 4:
		falhas.append("horário/dia não voltaram do save")
	if absf(integridade_antes - 45.0) > 0.5:
		falhas.append("estado inicial do cristal não era 45 (%.1f)" % integridade_antes)
	if absf(CristaisManager.integridades[1] - integridade_antes) > 0.5:
		falhas.append("integridade do cristal não voltou do save (%.1f vs %.1f)"
			% [CristaisManager.integridades[1], integridade_antes])
	if Exploracao.total_descoberto() != celulas_antes:
		falhas.append("névoa não voltou do save (%d vs %d)"
			% [Exploracao.total_descoberto(), celulas_antes])
	if not MundoPersistente.bau_aberto("bau_teste"):
		falhas.append("baú aberto não persistiu")
	if not MundoPersistente.boss_derrotado("vharkul", "floresta"):
		falhas.append("boss derrotado não persistiu")
	if GameState.ouro != 777:
		falhas.append("ouro não voltou do save")
	if MundoPersistente.hordas_ativas().size() != hordas_antes:
		falhas.append("hordas não persistiram")
	if QuestDB.estados != quests_antes:
		falhas.append("etapas de missão não persistiram")

	# migração de um save v1 escrito à mão
	var legado := {
		"nivel": 9, "xp": 5, "ouro": 123, "materiais": 2, "pocoes": 4,
		"quests": {"1": "done", "2": "ativa"}, "kills": {}, "seed": 42,
		"posicao": [1.0, 0.0, 2.0], "hp_atual": -1.0, "boss": false,
		"mochila": [], "equipado": {},
	}
	var f := FileAccess.open(SaveManager.caminho(2), FileAccess.WRITE)
	f.store_string(JSON.stringify(legado))
	f.close()
	var migrou := SaveManager.carregar(2)
	relatorio["casos"]["save"]["migracao_v1"] = {
		"carregou": migrou, "nivel": GameState.nivel, "ouro": GameState.ouro,
		"quest1": QuestDB.estado_de(1), "hora": snappedf(RelogioMundo.hora, 0.01),
		"hotbar_slots": InventoryManager.hotbar.size(),
	}
	if not migrou or GameState.nivel != 9 or GameState.ouro != 123:
		falhas.append("migração de save v1 não trouxe os campos antigos")
	if QuestDB.estado_de(1) != QuestDB.CONCLUIDA:
		falhas.append("migração de save v1 perdeu o estado das missões")
	if InventoryManager.hotbar.size() != 3:
		falhas.append("migração não criou a hotbar padrão")

	# arquivo corrompido cai para o backup
	SaveManager.salvar(1)
	SaveManager.salvar(1)   # gera o .bak
	var g := FileAccess.open(SaveManager.caminho(1), FileAccess.WRITE)
	g.store_string("{ isto nao e json valido")
	g.close()
	var recuperou := SaveManager.carregar(1)
	relatorio["casos"]["save"]["recuperou_de_backup"] = recuperou
	if not recuperou:
		falhas.append("save corrompido não caiu para o backup")
	SaveManager.apagar(1)
	SaveManager.apagar(2)

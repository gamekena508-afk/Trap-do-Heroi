extends Control
## HUD do jogo, no sistema visual único (`UITema`).
##
## Hierarquia: bloco de vitalidade à esquerda, recursos à direita, hotbar de
## exatamente três itens embaixo, objetivo ativo, relógio, barra de chefe,
## prompt de interação e minimapa com névoa. Responsivo a 1920x1080 e 1280x720.

const LARGURA_REF := 1920.0

var barra_hp: ProgressBar
var barra_xp: ProgressBar
var barra_stamina: ProgressBar
var lbl_nivel: Label
var lbl_hp: Label
var lbl_ouro: Label
var lbl_materiais: Label
var lbl_relogio: Label
var lbl_objetivo: Label
var lbl_toast: Label
var lbl_interacao: Label
var painel_toast: PanelContainer
var painel_boss: PanelContainer
var barra_boss: ProgressBar
var lbl_boss: Label
var lbl_fase_boss: Label
var _fase_tw: Tween
var painel_controles: PanelContainer
var minimapa: Minimapa
var celulas_hotbar: Array = []
var caixa_status: HBoxContainer

var _toast_tw: Tween
var _escala := 1.0

func _ready() -> void:
	UIManager.preencher_viewport(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tela := get_viewport().get_visible_rect().size
	# Responsividade: a 1280x720 tudo encolhe junto, sem cortar painel.
	_escala = clampf(tela.x / LARGURA_REF, 0.72, 1.25) * float(Config.ler("ui_escala", 1.0))

	_montar_vitalidade(tela)
	_montar_recursos(tela)
	_montar_relogio(tela)
	_montar_objetivo(tela)
	_montar_hotbar(tela)
	_montar_boss(tela)
	_montar_toast(tela)
	_montar_interacao(tela)
	_montar_controles(tela)
	_montar_minimapa(tela)
	_conectar()
	_on_hp(-1.0, GameState.hp_max())
	_atualizar_hotbar()
	_atualizar_relogio(RelogioMundo.hora)
	EventBus.prova.emit("hud")

func _f(v: float) -> float:
	return v * _escala

func _painel(pos: Vector2, tamanho: Vector2, detalhe: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.custom_minimum_size = tamanho
	p.size = tamanho
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UITema.painel_hud(detalhe, int(_f(12))))
	add_child(p)
	return p

# --------------------------------------------------------------- vitalidade

func _montar_vitalidade(_tela: Vector2) -> void:
	var painel := _painel(Vector2(_f(20), _f(18)), Vector2(_f(340), _f(132)), UITema.METAL)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(_f(5)))
	painel.add_child(col)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", int(_f(10)))
	col.add_child(linha)
	lbl_nivel = UITema.hud_texto("NÍVEL %d" % GameState.nivel, int(_f(28)), UITema.DOURADO)
	linha.add_child(lbl_nivel)
	lbl_hp = UITema.hud_texto("", int(_f(20)), UITema.PERGAMINHO)
	lbl_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(lbl_hp)

	barra_hp = UITema.barra(UITema.SANGUE, _f(22), _f(300))
	col.add_child(barra_hp)
	barra_xp = UITema.barra(UITema.AZUL, _f(10), _f(300))
	col.add_child(barra_xp)
	barra_stamina = UITema.barra(UITema.VERDE, _f(8), _f(300))
	barra_stamina.value = 100.0
	col.add_child(barra_stamina)

	caixa_status = HBoxContainer.new()
	caixa_status.add_theme_constant_override("separation", int(_f(6)))
	col.add_child(caixa_status)

func _montar_recursos(tela: Vector2) -> void:
	var largura := _f(250)
	var painel := _painel(Vector2(tela.x - largura - _f(20), _f(18)),
		Vector2(largura, _f(96)), UITema.DOURADO)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	painel.add_child(col)
	lbl_ouro = UITema.hud_texto("Ouro  %d" % GameState.ouro, int(_f(26)), UITema.DOURADO)
	lbl_ouro.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(lbl_ouro)
	lbl_materiais = UITema.hud_texto("Materiais  %d" % InventoryManager.contar_materiais(),
		int(_f(20)), UITema.PERGAMINHO)
	lbl_materiais.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(lbl_materiais)

func _montar_relogio(tela: Vector2) -> void:
	if not bool(Config.ler("mostrar_relogio", true)):
		return
	var largura := _f(250)
	var painel := _painel(Vector2(tela.x - largura - _f(20), _f(126)),
		Vector2(largura, _f(46)), UITema.METAL)
	lbl_relogio = UITema.hud_texto("", int(_f(22)), UITema.PERGAMINHO)
	lbl_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel.add_child(lbl_relogio)

func _montar_objetivo(_tela: Vector2) -> void:
	var painel := _painel(Vector2(_f(20), _f(164)), Vector2(_f(340), _f(56)), UITema.VERDE)
	lbl_objetivo = UITema.hud_texto(_texto_objetivo(), int(_f(19)), UITema.PERGAMINHO)
	lbl_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_objetivo.custom_minimum_size = Vector2(_f(310), 0)
	painel.add_child(lbl_objetivo)

# -------------------------------------------------------------------- hotbar

func _montar_hotbar(tela: Vector2) -> void:
	var lado := _f(78)
	var vao := _f(10)
	var largura := lado * InventoryManager.HOTBAR_TAM + vao * (InventoryManager.HOTBAR_TAM - 1)
	var base := Vector2((tela.x - largura) * 0.5, tela.y - lado - _f(96))
	celulas_hotbar.clear()
	for i in InventoryManager.HOTBAR_TAM:
		var celula := CelulaHotbar.new()
		celula.indice = i
		celula.position = base + Vector2(i * (lado + vao), 0)
		celula.custom_minimum_size = Vector2(lado, lado)
		celula.size = Vector2(lado, lado)
		celula.escala_ui = _escala
		add_child(celula)
		celulas_hotbar.append(celula)

func _atualizar_hotbar() -> void:
	for c in celulas_hotbar:
		if is_instance_valid(c):
			c.atualizar()

# ------------------------------------------------------------ chefe / toast

func _montar_boss(tela: Vector2) -> void:
	painel_boss = _painel(Vector2((tela.x - _f(760)) * 0.5, _f(24)),
		Vector2(_f(760), _f(76)), UITema.SANGUE)
	painel_boss.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(_f(4)))
	painel_boss.add_child(col)
	lbl_boss = UITema.hud_texto("", int(_f(24)), UITema.PERGAMINHO)
	lbl_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl_boss)
	# Fase em losangos: o jogador vê quantas viradas faltam sem ler número.
	lbl_fase_boss = UITema.hud_texto("", int(_f(16)), UITema.PERGAMINHO)
	lbl_fase_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl_fase_boss)
	barra_boss = UITema.barra(UITema.SANGUE, _f(18), _f(720))
	col.add_child(barra_boss)

func _montar_toast(tela: Vector2) -> void:
	painel_toast = _painel(Vector2((tela.x - _f(640)) * 0.5, _f(112)),
		Vector2(_f(640), _f(56)), UITema.METAL)
	painel_toast.modulate.a = 0.0
	lbl_toast = UITema.hud_texto("", int(_f(24)), UITema.PERGAMINHO)
	lbl_toast.custom_minimum_size = Vector2(_f(600), _f(34))
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel_toast.add_child(lbl_toast)

func _montar_interacao(tela: Vector2) -> void:
	var painel := _painel(Vector2((tela.x - _f(360)) * 0.5, tela.y * 0.62),
		Vector2(_f(360), _f(48)), UITema.DOURADO)
	painel.visible = false
	lbl_interacao = UITema.hud_texto("", int(_f(22)), UITema.PERGAMINHO)
	lbl_interacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel.add_child(lbl_interacao)
	lbl_interacao.set_meta("painel", painel)

func _montar_controles(tela: Vector2) -> void:
	if not bool(Config.ler("mostrar_controles", true)):
		return
	painel_controles = _painel(Vector2((tela.x - _f(900)) * 0.5, tela.y - _f(48)),
		Vector2(_f(900), _f(34)), UITema.MADEIRA_CLARA)
	var l := UITema.hud_texto(
		"WASD mover  ·  ESPAÇO pular  ·  SHIFT esquiva  ·  J atacar  ·  L guarda  ·  F mirar  ·  E interagir  ·  1 2 3 itens  ·  M mapa  ·  H habilidades  ·  C codex  ·  controle suportado",
		int(_f(16)), UITema.PERGAMINHO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel_controles.add_child(l)

func _montar_minimapa(tela: Vector2) -> void:
	var lado := _f(210)
	minimapa = Minimapa.new()
	minimapa.position = Vector2(tela.x - lado - _f(20), tela.y - lado - _f(20))
	minimapa.custom_minimum_size = Vector2(lado, lado)
	minimapa.size = Vector2(lado, lado)
	add_child(minimapa)

# ----------------------------------------------------------------- conexões

func _conectar() -> void:
	EventBus.hp_heroi_mudou.connect(_on_hp)
	EventBus.ouro_mudou.connect(func(v): lbl_ouro.text = "Ouro  %d" % v)
	EventBus.materiais_mudou.connect(func(v): lbl_materiais.text = "Materiais  %d" % v)
	EventBus.level_up.connect(_on_level)
	EventBus.toast.connect(_toast)
	EventBus.pocoes_mudou.connect(func(_v): _atualizar_hotbar())
	EventBus.hotbar_mudou.connect(_atualizar_hotbar)
	EventBus.item_pegado.connect(func(_i):
		lbl_materiais.text = "Materiais  %d" % InventoryManager.contar_materiais()
		InventoryManager.auto_preencher_hotbar())
	EventBus.boss_ativo.connect(_on_boss)
	EventBus.boss_fase.connect(_on_boss_fase)
	EventBus.boss_encerrado.connect(func():
		if painel_boss: painel_boss.visible = false
		if lbl_fase_boss: lbl_fase_boss.text = "")
	EventBus.quest_progresso.connect(func(_a, _b, _c, _d):
		if lbl_objetivo: lbl_objetivo.text = _texto_objetivo())
	RelogioMundo.hora_mudou.connect(_atualizar_relogio)
	CristaisManager.seguranca_mudou.connect(func(segura):
		_toast("Proteção da vila: %s" % ("ativa" if segura else "CAÍDA"),
			UITema.VERDE if segura else UITema.SANGUE))

func _process(_delta: float) -> void:
	_atualizar_interacao()
	_atualizar_stamina()
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi:
		Exploracao.visitar(heroi.global_position)

func _atualizar_interacao() -> void:
	if lbl_interacao == null:
		return
	var painel: Control = lbl_interacao.get_meta("painel")
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi == null or heroi._interagiveis.is_empty() or Dialogo.ativo:
		painel.visible = false
		return
	var alvo = heroi._interagiveis[0]
	painel.visible = true
	lbl_interacao.text = "[E]  %s" % str(alvo.prompt_texto)

func _atualizar_stamina() -> void:
	if barra_stamina == null:
		return
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi == null:
		return
	var pronto: float = 1.0 - clampf(heroi._roll_cd / Heroi.CD_ESQUIVA, 0.0, 1.0)
	barra_stamina.value = pronto * 100.0

func _atualizar_relogio(hora: float) -> void:
	if lbl_relogio == null:
		return
	var icone := "☀" if not RelogioMundo.e_noite() else "☾"
	lbl_relogio.text = "%s %s · dia %d" % [icone, RelogioMundo.hora_formatada(),
		RelogioMundo.dia]

func _texto_objetivo() -> String:
	return "◈ %s" % QuestDB.objetivo_ativo()

func _on_hp(hp: float, hp_max: float) -> void:
	var valor := hp_max if hp < 0.0 else hp
	barra_hp.value = valor / maxf(hp_max, 1.0) * 100.0
	lbl_hp.text = "%d / %d" % [int(valor), int(hp_max)]
	lbl_nivel.text = "NÍVEL %d" % GameState.nivel
	barra_xp.value = float(GameState.xp) / float(GameState.xp_necessario()) * 100.0

func _on_level(nivel: int) -> void:
	AudioManager.sfx("levelup")
	_toast("SUBIU DE NÍVEL — agora você é nível %d" % nivel, UITema.DOURADO)
	_on_hp(-1.0, GameState.hp_max())

func _on_boss(nome: String, hp: float, hp_max: float) -> void:
	if painel_boss == null:
		return
	painel_boss.visible = true
	lbl_boss.text = nome
	barra_boss.value = clampf(hp / maxf(hp_max, 1.0), 0.0, 1.0) * 100.0

func _on_boss_fase(nome: String, fase: int, total: int) -> void:
	if painel_boss == null:
		return
	painel_boss.visible = true
	lbl_boss.text = nome
	lbl_fase_boss.text = "◆".repeat(fase) + "◇".repeat(maxi(total - fase, 0))
	# Pulso no painel: a virada tem de ser vista mesmo com a barra cheia de
	# número. Cor volta ao normal sozinha para não deixar o HUD tingido.
	if _fase_tw:
		_fase_tw.kill()
	painel_boss.modulate = Color(2.0, 1.4, 1.4)
	_fase_tw = create_tween()
	_fase_tw.tween_property(painel_boss, "modulate", Color.WHITE, 0.7)

func _toast(texto: String, cor: Color) -> void:
	if painel_toast == null:
		return
	lbl_toast.text = texto
	lbl_toast.add_theme_color_override("font_color", cor)
	painel_toast.modulate.a = 1.0
	if _toast_tw:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(3.0)
	_toast_tw.tween_property(painel_toast, "modulate:a", 0.0,
		0.05 if bool(Config.ler("reduzir_movimento", false)) else 0.6)

# ---------------------------------------------------------------- hotbar UI

## Uma célula da hotbar: ícone por raridade, quantidade, cooldown e seleção.
class CelulaHotbar extends Control:
	var indice := 0
	var escala_ui := 1.0
	var _dados := {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		atualizar()

	func atualizar() -> void:
		_dados = InventoryManager.slot_hotbar(indice)
		queue_redraw()

	func _process(_d: float) -> void:
		if not _dados.is_empty() and float(_dados.get("cooldown", 0.0)) > 0.0:
			_dados = InventoryManager.slot_hotbar(indice)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var selecionado: bool = InventoryManager.hotbar_sel == indice
		var vazio: bool = _dados.is_empty()
		var estado := "bloqueado" if vazio else ("equipado" if selecionado else "normal")
		var sb := UITema.celula(estado)
		draw_style_box(sb, r)
		var fonte := ThemeDB.fallback_font
		# número da tecla
		draw_string(fonte, Vector2(6 * escala_ui, 18 * escala_ui), str(indice + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * escala_ui), UITema.METAL)
		if vazio:
			return
		var cor: Color = _dados.get("cor", UITema.PERGAMINHO)
		# marca do item: losango na cor da raridade
		var c := size * 0.5
		var lado := size.x * 0.26
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -lado), c + Vector2(lado, 0),
			c + Vector2(0, lado), c + Vector2(-lado, 0)]), cor)
		var qtd := int(_dados.get("qtd", 1))
		if qtd > 1 or str(_dados.get("nome", "")).begins_with("Poção"):
			draw_string(fonte, Vector2(size.x - 26 * escala_ui, size.y - 8 * escala_ui),
				"x%d" % qtd, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * escala_ui),
				UITema.PERGAMINHO)
		var cd := float(_dados.get("cooldown", 0.0))
		var cd_max := maxf(float(_dados.get("cooldown_max", 1.0)), 0.001)
		if cd > 0.0:
			var fracao := clampf(cd / cd_max, 0.0, 1.0)
			draw_rect(Rect2(Vector2(0, size.y * (1.0 - fracao)),
				Vector2(size.x, size.y * fracao)), Color(0, 0, 0, 0.6))

## Minimapa com névoa de guerra, marcadores distintos e recorte circular.
class Minimapa extends Control:
	const RAIO_MUNDO := 70.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	## Onde fica o objetivo da missão ativa, em coordenadas do mundo.
	## `Vector2.INF` = não há objetivo com lugar conhecido.
	func _alvo_do_objetivo() -> Vector2:
		var id := QuestDB.quest_ativa_id() if QuestDB.has_method("quest_ativa_id") else -1
		if id < 0:
			return Vector2.INF
		var etapa := QuestDB.etapa_atual(id)
		var chave := str(etapa.get("chave", ""))
		if chave.is_empty():
			return Vector2.INF
		# Alvo de "falar" é um NPC que está na cena; o resto cai no ponto de
		# interesse de mesmo nome, se ele já tiver sido descoberto.
		if str(etapa.get("tipo", "")) == "falar":
			for n in get_tree().get_nodes_in_group("npcs"):
				if is_instance_valid(n) and str(n.tipo) == chave:
					return Vector2(n.global_position.x, n.global_position.z)
		for p in Exploracao.pontos_descobertos(Exploracao.regiao_atual):
			if str(p.get("chave", "")).contains(chave):
				var l: Array = p.get("pos", [0.0, 0.0])
				return Vector2(float(l[0]), float(l[1]))
		return Vector2.INF

	func _draw() -> void:
		var c := size / 2.0
		var raio: float = size.x * 0.46
		var escala: float = raio / RAIO_MUNDO
		draw_circle(c, raio + 5.0, Color(0.05, 0.04, 0.03, 0.85))
		var heroi = get_tree().get_first_node_in_group("heroi")
		if heroi == null:
			draw_arc(c, raio, 0, TAU, 48, UITema.METAL, 3.0)
			return
		# névoa: célula não visitada fica apagada
		var passo: float = Exploracao.CELULA * escala
		var celula_heroi := Exploracao.celula_de(heroi.global_position)
		var alcance := int(RAIO_MUNDO / Exploracao.CELULA) + 1
		for dx in range(-alcance, alcance + 1):
			for dz in range(-alcance, alcance + 1):
				var cel := Vector2i(celula_heroi.x + dx, celula_heroi.y + dz)
				var centro_mundo := Vector2((cel.x + 0.5) * Exploracao.CELULA,
					(cel.y + 0.5) * Exploracao.CELULA)
				var rel := (centro_mundo - Vector2(heroi.global_position.x,
					heroi.global_position.z)) * escala
				if rel.length() > raio:
					continue
				var conhecida: bool = Exploracao.conhecida(Exploracao.regiao_atual, cel)
				draw_rect(Rect2(c + rel - Vector2(passo, passo) * 0.5,
					Vector2(passo, passo)),
					Color(0.16, 0.20, 0.14, 0.55) if conhecida
					else Color(0.03, 0.03, 0.04, 0.92))
		# pontos de interesse descobertos
		for p in Exploracao.pontos_descobertos(Exploracao.regiao_atual):
			var lista: Array = p.get("pos", [0.0, 0.0])
			var rel := (Vector2(float(lista[0]), float(lista[1]))
				- Vector2(heroi.global_position.x, heroi.global_position.z)) * escala
			if rel.length() > raio - 4.0:
				rel = rel.normalized() * (raio - 6.0)
			_marcador(c + rel, str(p.get("tipo", "marco")))
		# inimigos
		for e in get_tree().get_nodes_in_group("inimigos"):
			if not is_instance_valid(e) or e.morto:
				continue
			var d: Vector3 = e.global_position - heroi.global_position
			var p2 := Vector2(d.x, d.z) * escala
			if p2.length() < raio - 4.0:
				var chefe: bool = bool(e.config.get("chefe", false))
				draw_circle(c + p2, 4.0 if chefe else 3.0,
					Color("ff3a2a") if chefe else Color("c9463d"))
		# npcs
		for n in get_tree().get_nodes_in_group("npcs"):
			if not is_instance_valid(n):
				continue
			var d: Vector3 = n.global_position - heroi.global_position
			var p2 := Vector2(d.x, d.z) * escala
			if p2.length() < raio - 4.0:
				draw_circle(c + p2, 2.5, Color("6fd6e8"))
		# OBJETIVO ATIVO — §32 pede "distância e prioridade de marcadores".
		#
		# Prioridade quer dizer: este é desenhado por ÚLTIMO entre os alvos, para
		# ficar por cima, e NUNCA é descartado por estar longe. Marcador que some
		# quando o alvo está distante é exatamente o que falha quando o jogador
		# mais precisa dele.
		var alvo := _alvo_do_objetivo()
		if alvo != Vector2.INF:
			var rel := (alvo - Vector2(heroi.global_position.x,
				heroi.global_position.z)) * escala
			var dist_m: float = rel.length() / escala
			var fora := rel.length() > raio - 8.0
			if fora:
				rel = rel.normalized() * (raio - 10.0)
			draw_circle(c + rel, 6.5, Color(0.05, 0.04, 0.03, 0.9))
			draw_circle(c + rel, 5.0, Color("e8c66a"))
			# Fora do alcance vira seta: o jogador precisa saber que é direção,
			# não posição.
			if fora:
				var dir := rel.normalized()
				var lado := Vector2(-dir.y, dir.x) * 4.0
				draw_polygon([c + rel + dir * 8.0, c + rel + lado,
					c + rel - lado], [Color("e8c66a")])
			var txt := "%d m" % int(round(dist_m))
			var fonte := ThemeDB.fallback_font
			draw_string(fonte, c + rel + Vector2(8, -6), txt,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f0e6c8"))
		# jogador e direção
		draw_circle(c, 4.0, Color("d8e86a"))
		var frente: Vector3 = heroi.global_transform.basis.z
		draw_line(c, c + Vector2(frente.x, frente.z) * 12.0, Color("f0e6c8"), 2.0)
		draw_arc(c, raio, 0, TAU, 48, UITema.METAL, 3.0)

	func _marcador(pos: Vector2, tipo: String) -> void:
		match tipo:
			"cidade":
				draw_rect(Rect2(pos - Vector2(4, 4), Vector2(8, 8)), UITema.DOURADO)
			"portal":
				draw_circle(pos, 4.0, Color("9a6ad9"))
			"dungeon":
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(0, -5), pos + Vector2(5, 4), pos + Vector2(-5, 4)]),
					Color("c9463d"))
			_:
				draw_circle(pos, 3.0, UITema.PERGAMINHO)

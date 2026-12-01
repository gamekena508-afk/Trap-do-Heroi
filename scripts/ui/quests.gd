extends Control
## Diário de missões: aceitar, recusar, etapas encadeadas, prévia de recompensa
## e separação por ativa / disponível / concluída / história.
##
## A lista de missões saiu daqui para `QuestDB` (autoload), que é quem guarda
## progresso por etapa e persiste no save.

const TAM := Vector2(1020, 720)

var aba := "ativa"
var lista: VBoxContainer

func _ready() -> void:
	UIManager.centralizar(self, TAM)
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho())
	add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)
	col.add_child(UITema.titulo("Diário de Missões", 36))
	col.add_child(UITema.filete())

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	col.add_child(abas)
	for par in [["ativa", "Ativas"], ["disponivel", "Disponíveis"],
			["done", "Concluídas"], ["historia", "História"]]:
		var b := UITema.botao(str(par[1]))
		b.pressed.connect(_trocar_aba.bind(str(par[0])))
		abas.add_child(b)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.custom_minimum_size = Vector2(0,
		clampf(UIManager.area_util().y - 240.0, 200.0, 480.0))
	col.add_child(rolagem)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 10)
	rolagem.add_child(lista)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(rodape)
	var fechar := UITema.botao("Fechar", 200)
	fechar.pressed.connect(func(): UIManager.fechar_tela("quests"))
	rodape.add_child(fechar)

	QuestDB.etapa_avancou.connect(func(_a, _b, _c, _d): _preencher())
	QuestDB.concluida.connect(func(_id): _preencher())
	_preencher()
	fechar.grab_focus()

func _trocar_aba(nova: String) -> void:
	aba = nova
	_preencher()

func _preencher() -> void:
	for f in lista.get_children():
		f.queue_free()
	var mostradas := 0
	for q in QuestDB.QUESTS:
		var id := int(q["id"])
		var estado := QuestDB.estado_de(id)
		var visivel := false
		match aba:
			"ativa":
				visivel = estado == QuestDB.ATIVA
			"disponivel":
				visivel = QuestDB.pode_aceitar(id) or estado == QuestDB.DISPONIVEL
			"done":
				visivel = estado == QuestDB.CONCLUIDA
			"historia":
				visivel = bool(q.get("historia", false))
		if not visivel:
			continue
		mostradas += 1
		lista.add_child(_cartao(q, estado))
	if mostradas == 0:
		# Estado vazio explícito, em vez de painel em branco.
		var vazio := UITema.corpo("Nada nesta aba por enquanto.", 22, UITema.TINTA_CLARA)
		vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lista.add_child(vazio)

func _cartao(q: Dictionary, estado: String) -> PanelContainer:
	var id := int(q["id"])
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f2e8cf") if estado != QuestDB.CONCLUIDA else Color("dfeacb")
	sb.border_color = UITema.VERDE if estado == QuestDB.CONCLUIDA else UITema.MADEIRA_CLARA
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	col.add_child(topo)
	topo.add_child(UITema.titulo(str(q["titulo"]), 26))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	topo.add_child(UITema.corpo(_rotulo(estado), 20,
		UITema.VERDE if estado == QuestDB.CONCLUIDA else UITema.TINTA_CLARA))

	col.add_child(UITema.corpo(str(q.get("resumo", "")), 19, UITema.TINTA_CLARA))

	var etapas: Array = q.get("etapas", [])
	var i_atual := int(QuestDB.estados.get(id, {}).get("etapa", 0))
	var progresso := int(QuestDB.estados.get(id, {}).get("progresso", 0))
	for i in etapas.size():
		var e: Dictionary = etapas[i]
		var marca := "·"
		if estado == QuestDB.CONCLUIDA or i < i_atual:
			marca = "✔"
		elif i == i_atual and estado == QuestDB.ATIVA:
			marca = "▶"
		var texto := "%s  %s" % [marca, str(e.get("desc", ""))]
		if i == i_atual and estado == QuestDB.ATIVA:
			texto += "   (%d/%d)" % [progresso, int(e.get("meta", 1))]
		col.add_child(UITema.corpo(texto, 20))

	col.add_child(UITema.corpo("Recompensa: %s" % QuestDB.previa_recompensa(id),
		19, UITema.DOURADO.darkened(0.35)))

	if QuestDB.pode_aceitar(id):
		var acoes := HBoxContainer.new()
		acoes.add_theme_constant_override("separation", 8)
		col.add_child(acoes)
		var aceitar := UITema.botao("Aceitar", 160)
		aceitar.pressed.connect(func():
			QuestDB.aceitar(id)
			_preencher())
		acoes.add_child(aceitar)
		var recusar := UITema.botao("Recusar", 160)
		recusar.pressed.connect(func():
			QuestDB.recusar(id)
			_preencher())
		acoes.add_child(recusar)
	elif estado == QuestDB.DISPONIVEL:
		var faltam: Array[String] = []
		for pre in q.get("prereq", []):
			if QuestDB.estado_de(int(pre)) != QuestDB.CONCLUIDA:
				faltam.append(QuestDB.titulo_de(int(pre)))
		if faltam.size() > 0:
			col.add_child(UITema.corpo("Bloqueada: conclua %s" % ", ".join(faltam),
				18, UITema.SANGUE))
	return p

func _rotulo(estado: String) -> String:
	match estado:
		QuestDB.ATIVA:
			return "em andamento"
		QuestDB.CONCLUIDA:
			return "concluída"
		QuestDB.RECUSADA:
			return "recusada"
	return "disponível"

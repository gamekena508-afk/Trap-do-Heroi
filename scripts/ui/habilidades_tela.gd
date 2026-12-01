extends Control
## Árvore de habilidades (§13): três ramos lado a lado, pontos disponíveis,
## motivo do bloqueio escrito por extenso e o ápice destacado.
##
## Decisão de interface: quando um nó não pode ser comprado, a tela diz **por
## que** ("exige nível 9", "faltam pontos (1 de 2)"). Botão cinza sem
## explicação faz o jogador achar que o jogo travou.

const TAM := Vector2(1180, 740)

var col_ramo := {}
var lbl_pontos: Label
var lbl_apice: Label

func _ready() -> void:
	UIManager.preencher_viewport(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho(20))
	UIManager.centralizar(painel, TAM)
	add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	col.add_child(topo)
	topo.add_child(UITema.titulo("Caminhos", 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_pontos = UITema.corpo("", 22, UITema.TINTA_CLARA)
	topo.add_child(lbl_pontos)
	col.add_child(UITema.filete())

	lbl_apice = UITema.corpo("", 19, UITema.TINTA_CLARA)
	lbl_apice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(lbl_apice)

	# DEFEITO MEDIDO em `tests/prova_06_ui_habilidades_tela.png`: a primeira
	# versão tirava a largura da coluna de `UIManager.area_util()`, ou seja do
	# VIEWPORT (1920 de base, porque `--resolution` muda a janela e não o
	# viewport). O painel, esse, é limitado a `TAM.x` por `centralizar`. Resultado:
	# três colunas de ~587 dentro de um painel de 1180 — a coluna "Trilha" e o
	# botão "Fechar" saíam da tela.
	#
	# A largura da coluna tem de sair do PAINEL, nunca do viewport.
	var painel_larg: float = minf(TAM.x, UIManager.area_util().x)
	var larg: float = maxf((painel_larg - 3.0 * 16.0 - 2.0 * 20.0 - 24.0) / 3.0, 200.0)
	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 16)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	for ramo in Habilidades.RAMOS:
		var rolagem := ScrollContainer.new()
		rolagem.custom_minimum_size = Vector2(larg, 0)
		rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		meio.add_child(rolagem)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rolagem.add_child(v)
		v.add_child(UITema.titulo(str(Habilidades.RAMOS[ramo]), 25))
		col_ramo[ramo] = v

	col.add_child(UITema.filete())
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 10)
	col.add_child(baixo)
	var b_respec := UITema.botao("Redistribuir (%d ouro)" % Habilidades.CUSTO_RESPEC)
	b_respec.pressed.connect(func():
		if not Habilidades.respec():
			EventBus.toast.emit("Ouro insuficiente ou nada a redistribuir",
				Color("e2a04a"))
		_preencher())
	baixo.add_child(b_respec)
	var e2 := Control.new()
	e2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baixo.add_child(e2)
	var b_fechar := UITema.botao("Fechar")
	b_fechar.pressed.connect(func(): UIManager.fechar_tela("habilidades_tela"))
	baixo.add_child(b_fechar)

	_preencher()

func _preencher() -> void:
	lbl_pontos.text = "Pontos: %d  ·  nível %d" % [Habilidades.disponiveis(), GameState.nivel]
	if Habilidades.apice == "":
		lbl_apice.text = "Nenhum ápice escolhido. Escolher um tranca os outros dois nesta partida."
	else:
		lbl_apice.text = "Ápice: %s — os outros dois caminhos estão trancados." \
			% str(Habilidades.NOS[Habilidades.apice]["nome"])
	for ramo in col_ramo:
		var v: VBoxContainer = col_ramo[ramo]
		for f in v.get_children():
			if f is PanelContainer:
				f.queue_free()
		for id in Habilidades.NOS:
			var no: Dictionary = Habilidades.NOS[id]
			if str(no["ramo"]) != ramo:
				continue
			v.add_child(_cartao(id, no))

func _cartao(id: String, no: Dictionary) -> PanelContainer:
	var comprado: bool = Habilidades.comprados.has(id)
	var motivo := Habilidades.motivo_bloqueio(id)
	var p := PanelContainer.new()
	var cor: Color = UITema.DOURADO if bool(no["apice"]) else UITema.TINTA
	p.add_theme_stylebox_override("panel",
		UITema.moldura(cor, 0.30 if comprado else 0.12))
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	p.add_child(c)
	var cab := HBoxContainer.new()
	c.add_child(cab)
	var marca := "◆ " if bool(no["apice"]) else ""
	cab.add_child(UITema.corpo("%s%s" % [marca, str(no["nome"])], 20,
		UITema.DOURADO if comprado else UITema.TINTA))
	var e := Control.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(e)
	cab.add_child(UITema.corpo("%d pt" % int(no["custo"]), 17, UITema.TINTA_CLARA))
	var d := UITema.corpo(str(no["descricao"]), 16, UITema.TINTA_CLARA)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(d)
	if comprado:
		c.add_child(UITema.corpo("comprado", 15, UITema.DOURADO))
	elif motivo == "":
		var b := UITema.botao("Comprar")
		b.pressed.connect(func():
			if Habilidades.comprar(id):
				AudioManager.sfx("levelup")
			_preencher())
		c.add_child(b)
	else:
		# O motivo escrito é o item de interface que evita "o jogo travou".
		c.add_child(UITema.corpo(motivo, 15, Color("9a6a5a")))
	return p

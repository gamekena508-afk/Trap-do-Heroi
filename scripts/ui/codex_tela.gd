extends Control
## Codex: bestiário e diário de descobertas (§16).
##
## Decisão de interface: o verbete fechado **aparece na lista**, com o nome
## oculto e a razão de estar fechado ("derrote para descobrir"). Esconder a
## linha inteira faria o jogador não saber que existe algo a achar; mostrar o
## texto entregaria a lore de graça. A silhueta do que falta é o convite.

const TAM := Vector2(1120, 720)

var lista: VBoxContainer
var detalhe: VBoxContainer
var lbl_progresso: Label
var aba := "besta"
var selecionado := ""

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
	topo.add_child(UITema.titulo("Codex de Carvalho", 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_progresso = UITema.corpo("", 21, UITema.TINTA_CLARA)
	topo.add_child(lbl_progresso)
	col.add_child(UITema.filete())

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	col.add_child(abas)
	for par in [["besta", "Bestiário"], ["lugar", "Lugares"], ["tema", "Carvalho"]]:
		var b := UITema.botao(str(par[1]))
		b.pressed.connect(func():
			aba = str(par[0])
			selecionado = ""
			_preencher())
		abas.add_child(b)

	# Largura da coluna sai do PAINEL, não do viewport: essa lição já custou uma
	# tela vazando pela direita em `habilidades_tela.gd`.
	var painel_larg: float = minf(TAM.x, UIManager.area_util().x)
	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 18)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)

	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(painel_larg * 0.36, 0)
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(rol)
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(lista)

	var rol2 := ScrollContainer.new()
	rol2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(rol2)
	detalhe = VBoxContainer.new()
	detalhe.add_theme_constant_override("separation", 8)
	detalhe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(detalhe)

	col.add_child(UITema.filete())
	var baixo := HBoxContainer.new()
	col.add_child(baixo)
	var e2 := Control.new()
	e2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baixo.add_child(e2)
	var fechar := UITema.botao("Fechar")
	fechar.pressed.connect(func(): UIManager.fechar_tela("codex_tela"))
	baixo.add_child(fechar)

	_preencher()

func _preencher() -> void:
	var p := Codex.progresso()
	lbl_progresso.text = "Descoberto: %d de %d  (%d%%)" % [p["abertos"], p["total"], p["pct"]]
	for f in lista.get_children():
		f.queue_free()
	for f in detalhe.get_children():
		f.queue_free()

	var ids := []
	match aba:
		"besta": ids = Codex.BESTIARIO.keys()
		"lugar": ids = Codex.LUGARES.keys()
		"tema": ids = ["cristais"]
	for id in ids:
		lista.add_child(_linha(str(id)))
	if selecionado != "":
		_mostrar(selecionado)
	else:
		var d := UITema.corpo("Escolha um verbete à esquerda.", 19, UITema.TINTA_CLARA)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detalhe.add_child(d)

func _linha(id: String) -> Button:
	var conhecido := Codex.aberto(aba, id)
	var rotulo := Codex.nome(aba, id) if conhecido else "? ? ?"
	if conhecido and aba == "besta":
		rotulo += "  %s" % "★".repeat(Codex.nivel(aba, id))
	var b := UITema.botao(rotulo)
	b.disabled = not conhecido
	b.pressed.connect(func():
		selecionado = id
		_preencher())
	return b

func _mostrar(id: String) -> void:
	if not Codex.aberto(aba, id):
		return
	detalhe.add_child(UITema.titulo(Codex.nome(aba, id), 27))
	if aba == "besta":
		var mortes := int(GameState.kills.get(id, 0))
		var n := Codex.nivel(aba, id)
		detalhe.add_child(UITema.corpo(
			"Derrotados: %d   ·   conhecimento %d de %d" % [mortes, n, Codex.MARCOS.size()],
			17, UITema.TINTA_CLARA))
		if n < Codex.MARCOS.size():
			var falta: int = Codex.MARCOS[n] - mortes
			detalhe.add_child(UITema.corpo(
				"Mais %d para aprender outra coisa sobre ele." % maxi(falta, 1),
				16, Color("9a6a5a")))
	var t := UITema.corpo(Codex.texto(aba, id), 19, UITema.TINTA)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhe.add_child(t)

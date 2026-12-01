extends Control
## Mapa grande navegável: névoa por célula, marcadores com legenda, seleção de
## objetivo e progresso de exploração. Fecha com M ou ESC.

const TAM := Vector2(1180, 760)

var tela: MapaDesenho
var lbl_info: Label
var objetivo_selecionado := ""

func _ready() -> void:
	UIManager.centralizar(self, TAM)
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho())
	add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 16)
	col.add_child(topo)
	topo.add_child(UITema.titulo("Mapa — %s" % Exploracao.regiao_atual.capitalize(), 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_info = UITema.corpo("Explorado: %d células" % Exploracao.total_descoberto(), 20)
	topo.add_child(lbl_info)
	col.add_child(UITema.filete())

	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 14)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)

	tela = MapaDesenho.new()
	tela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tela.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tela.custom_minimum_size = Vector2(
		clampf(UIManager.area_util().x - 340.0, 360.0, 840.0),
		clampf(UIManager.area_util().y - 170.0, 280.0, 600.0))
	meio.add_child(tela)

	var lateral := VBoxContainer.new()
	lateral.custom_minimum_size = Vector2(
		clampf(UIManager.area_util().x * 0.24, 190.0, 280.0), 0)
	lateral.add_theme_constant_override("separation", 8)
	meio.add_child(lateral)
	lateral.add_child(UITema.titulo("Legenda", 24))
	for par in [["Cidade", UITema.DOURADO], ["Portal", Color("9a6ad9")],
			["Masmorra", UITema.SANGUE], ["Marco", UITema.TINTA_CLARA],
			["Acampamento", Color("c9463d")], ["Horda", Color("ff8a3c")]]:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		var cor := ColorRect.new()
		cor.color = par[1]
		cor.custom_minimum_size = Vector2(18, 18)
		linha.add_child(cor)
		linha.add_child(UITema.corpo(str(par[0]), 19))
		lateral.add_child(linha)
	lateral.add_child(UITema.filete())
	lateral.add_child(UITema.titulo("Objetivos", 24))
	var descobertos := Exploracao.pontos_descobertos(Exploracao.regiao_atual)
	if descobertos.is_empty():
		lateral.add_child(UITema.corpo("Nada descoberto por aqui ainda.", 18))
	for p in descobertos:
		var b := UITema.botao(str(p.get("nome", "?")))
		b.pressed.connect(_selecionar.bind(str(p.get("nome", ""))))
		lateral.add_child(b)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(rodape)
	var fechar := UITema.botao("Fechar  [M]", 200)
	fechar.pressed.connect(func(): UIManager.fechar_tela("mapa"))
	rodape.add_child(fechar)
	fechar.grab_focus()

func _selecionar(nome: String) -> void:
	objetivo_selecionado = nome
	tela.objetivo = nome
	EventBus.toast.emit("Objetivo marcado: %s" % nome, UITema.DOURADO)
	tela.queue_redraw()

## Desenho do mapa com névoa, marcadores e o jogador.
class MapaDesenho extends Control:
	const ALCANCE := 340.0
	var objetivo := ""

	func _draw() -> void:
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color("2a2418")
		fundo.set_corner_radius_all(8)
		fundo.border_color = UITema.MADEIRA
		fundo.set_border_width_all(4)
		draw_style_box(fundo, Rect2(Vector2.ZERO, size))
		var heroi = get_tree().get_first_node_in_group("heroi")
		var centro_mundo := Vector2.ZERO
		if heroi:
			centro_mundo = Vector2(heroi.global_position.x, heroi.global_position.z)
		var escala: float = minf(size.x, size.y) / (ALCANCE * 2.0)
		var c := size * 0.5

		# névoa por célula
		var passo: float = Exploracao.CELULA * escala
		var alcance := int(ALCANCE / Exploracao.CELULA) + 1
		var cel0 := Exploracao.celula_de(Vector3(centro_mundo.x, 0, centro_mundo.y))
		for dx in range(-alcance, alcance + 1):
			for dz in range(-alcance, alcance + 1):
				var cel := Vector2i(cel0.x + dx, cel0.y + dz)
				var mundo := Vector2((cel.x + 0.5) * Exploracao.CELULA,
					(cel.y + 0.5) * Exploracao.CELULA)
				var p := c + (mundo - centro_mundo) * escala
				if p.x < 0 or p.y < 0 or p.x > size.x or p.y > size.y:
					continue
				var vista: bool = Exploracao.conhecida(Exploracao.regiao_atual, cel)
				draw_rect(Rect2(p - Vector2(passo, passo) * 0.5, Vector2(passo, passo)),
					Color(0.22, 0.28, 0.18, 0.75) if vista else Color(0.06, 0.05, 0.05, 0.95))

		# acampamentos e hordas conhecidos
		for a in MundoPersistente.acampamentos_ativos():
			var pos: Array = a.get("pos", [0.0, 0.0])
			var mundo := Vector2(float(pos[0]), float(pos[1]))
			var cel := Exploracao.celula_de(Vector3(mundo.x, 0, mundo.y))
			if not Exploracao.conhecida("floresta", cel):
				continue
			var p := c + (mundo - centro_mundo) * escala
			draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), Color("c9463d"))
			draw_string(ThemeDB.fallback_font, p + Vector2(8, 4),
				"nv%d" % int(a.get("nivel", 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				UITema.PERGAMINHO)
		for h in MundoPersistente.hordas_ativas():
			var pos: Array = h.get("pos", [0.0, 0.0])
			var p := c + (Vector2(float(pos[0]), float(pos[1])) - centro_mundo) * escala
			draw_circle(p, 6.0, Color("ff8a3c"))

		# pontos de interesse
		for p_dados in Exploracao.pontos_descobertos(Exploracao.regiao_atual):
			var lista: Array = p_dados.get("pos", [0.0, 0.0])
			var p := c + (Vector2(float(lista[0]), float(lista[1])) - centro_mundo) * escala
			var cor := UITema.TINTA_CLARA
			match str(p_dados.get("tipo", "")):
				"cidade": cor = UITema.DOURADO
				"portal": cor = Color("9a6ad9")
				"dungeon": cor = UITema.SANGUE
			draw_circle(p, 7.0, cor)
			draw_string(ThemeDB.fallback_font, p + Vector2(10, 5),
				str(p_dados.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				UITema.PERGAMINHO)
			if objetivo != "" and str(p_dados.get("nome", "")) == objetivo:
				draw_arc(p, 14.0, 0, TAU, 24, UITema.DOURADO, 3.0)

		# jogador
		draw_circle(c, 6.0, Color("d8e86a"))
		if heroi:
			var frente: Vector3 = heroi.global_transform.basis.z
			draw_line(c, c + Vector2(frente.x, frente.z) * 18.0, UITema.PERGAMINHO, 2.0)

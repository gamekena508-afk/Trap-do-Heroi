extends Control
## Forja do Ferreiro Brunno: receitas descobertas, materiais por categoria,
## quantidade possuída/necessária, prévia do item, confirmação, erro explicado
## e progressão do ferreiro. O upgrade numérico continua, numa aba própria.

const TAM := Vector2(1120, 720)

var lista: VBoxContainer
var detalhe: VBoxContainer
var lbl_ferreiro: Label
var aba := "forjar"
var receita_sel := ""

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
	topo.add_child(UITema.titulo("Forja de Carvalho", 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_ferreiro = UITema.corpo("", 21, UITema.TINTA_CLARA)
	topo.add_child(lbl_ferreiro)
	col.add_child(UITema.filete())

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	col.add_child(abas)
	for par in [["forjar", "Forjar"], ["melhorar", "Melhorar equipamento"],
			["materiais", "Materiais"]]:
		var b := UITema.botao(str(par[1]))
		b.pressed.connect(func():
			aba = str(par[0])
			receita_sel = ""
			_preencher())
		abas.add_child(b)

	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 18)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	var util := UIManager.area_util()
	var largura_det: float = clampf(util.x * 0.28, 220.0, 360.0)
	var largura_lista: float = maxf(util.x - largura_det - 90.0, 320.0)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Sem desligar a rolagem horizontal o cartão ficava mais largo que a área e
	# o botão "Ver" era cortado pela metade.
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.custom_minimum_size = Vector2(largura_lista,
		clampf(util.y - 260.0, 200.0, 460.0))
	meio.add_child(rolagem)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.custom_minimum_size = Vector2(largura_lista - 20.0, 0)
	lista.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista)

	detalhe = VBoxContainer.new()
	detalhe.custom_minimum_size = Vector2(largura_det, 0)
	detalhe.add_theme_constant_override("separation", 8)
	meio.add_child(detalhe)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(rodape)
	var fechar := UITema.botao("Sair da forja", 240)
	fechar.pressed.connect(func(): UIManager.fechar_tela("ferreiro"))
	rodape.add_child(fechar)

	ReceitaDB.forjado.connect(func(_id, _item): _preencher())
	ReceitaDB.ferreiro_subiu.connect(func(_n): _preencher())
	# Abre já com a primeira receita conhecida selecionada: a coluna de prévia
	# vazia era um campo creme sem informação nenhuma.
	for r in ReceitaDB.RECEITAS:
		if ReceitaDB.conhecida(str(r["id"])):
			receita_sel = str(r["id"])
			break
	_preencher()
	fechar.grab_focus()

func _preencher() -> void:
	lbl_ferreiro.text = "Ferreiro nível %d   ·   %d/%d de prática   ·   Ouro %d" % [
		ReceitaDB.nivel_ferreiro, ReceitaDB.xp_ferreiro,
		ReceitaDB.xp_para_subir(), GameState.ouro]
	for f in lista.get_children():
		f.queue_free()
	match aba:
		"forjar":
			_lista_receitas()
		"melhorar":
			_lista_upgrades()
		"materiais":
			_lista_materiais()
	_mostrar_detalhe()

func _lista_receitas() -> void:
	var mostradas := 0
	for r in ReceitaDB.RECEITAS:
		var id := str(r["id"])
		if not ReceitaDB.conhecida(id):
			continue
		mostradas += 1
		lista.add_child(_cartao_receita(r))
	if mostradas == 0:
		lista.add_child(UITema.corpo(
			"Nenhuma receita aprendida. Cace, explore e volte.", 21, UITema.TINTA_CLARA))
	var ocultas := ReceitaDB.RECEITAS.size() - mostradas
	if ocultas > 0:
		lista.add_child(UITema.corpo("%d receita(s) ainda por descobrir." % ocultas,
			18, UITema.TINTA_CLARA))

func _cartao_receita(r: Dictionary) -> PanelContainer:
	var id := str(r["id"])
	var p := PanelContainer.new()
	var pode := ReceitaDB.pode_forjar(id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f2e8cf") if pode else Color("e3dac4")
	sb.border_color = UITema.VERDE if pode else Color("b8a888")
	if receita_sel == id:
		sb.border_color = UITema.DOURADO
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	p.add_child(linha)

	var icone := Inventario_IconeItem.new()
	icone.tipo = str(r["tipo"])
	icone.cor = ItemDB.CORES_RARIDADE[int(r.get("raridade", 0))]
	icone.custom_minimum_size = Vector2(56, 56)
	linha.add_child(icone)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(col)
	col.add_child(UITema.titulo(str(r["nome"]), 23))
	col.add_child(UITema.corpo(str(r.get("resumo", "")), 18, UITema.TINTA_CLARA))
	# Cada custo é pintado pelo PRÓPRIO estado. Antes tudo virava vermelho por
	# causa de um único material faltando, e "Ouro 1270/90" aparecia em
	# vermelho com ouro de sobra.
	var custos := HBoxContainer.new()
	custos.add_theme_constant_override("separation", 14)
	col.add_child(custos)
	for cat in r.get("custo", {}):
		var precisa := int(r["custo"][cat])
		var tem := ReceitaDB.contar_material(str(cat))
		custos.add_child(UITema.corpo(
			"%s %d/%d" % [ReceitaDB.CATEGORIAS.get(cat, cat), tem, precisa], 18,
			UITema.TINTA if tem >= precisa else UITema.SANGUE))
	var ouro := int(r.get("ouro", 0))
	custos.add_child(UITema.corpo("Ouro %d/%d" % [GameState.ouro, ouro], 18,
		UITema.TINTA if GameState.ouro >= ouro else UITema.SANGUE))

	var b := UITema.botao("Ver", 120)
	b.pressed.connect(func():
		receita_sel = id
		_preencher())
	linha.add_child(b)
	return p

func _lista_upgrades() -> void:
	var algum := false
	for slot in InventoryManager.equipado:
		var it = InventoryManager.equipado[slot]
		if it == null:
			continue
		algum = true
		lista.add_child(_cartao_upgrade(slot, it))
	if not algum:
		lista.add_child(UITema.corpo("Nada equipado para melhorar.", 21,
			UITema.TINTA_CLARA))

func _cartao_upgrade(slot: String, it: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITema.celula("normal"))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	p.add_child(linha)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(col)
	col.add_child(UITema.titulo(str(it.get("nome", "")), 22, UITema.PERGAMINHO))
	col.add_child(UITema.corpo(ItemDB.desc(it), 18, UITema.PERGAMINHO))
	var nivel := int(it.get("nivel_up", 0))
	var custo_ouro := 60 * (nivel + 1)
	var custo_mat := 2 * (nivel + 1)
	col.add_child(UITema.corpo("Melhoria +%d  ·  %d ouro  ·  %d sucata"
		% [nivel + 1, custo_ouro, custo_mat], 18, UITema.DOURADO))
	var b := UITema.botao("Melhorar", 180)
	b.disabled = nivel >= 5
	b.pressed.connect(func():
		if nivel >= 5:
			EventBus.toast.emit("Já está no limite.", Color("c9a13a"))
			return
		if GameState.ouro < custo_ouro:
			EventBus.toast.emit("Faltam %d de ouro." % (custo_ouro - GameState.ouro),
				UITema.SANGUE)
			return
		if ReceitaDB.contar_material("sucata") < custo_mat:
			EventBus.toast.emit("Faltam %d de sucata."
				% (custo_mat - ReceitaDB.contar_material("sucata")), UITema.SANGUE)
			return
		GameState.ganhar_ouro(-custo_ouro)
		ReceitaDB.gastar_material("sucata", custo_mat)
		ItemDB.aplicar_upgrade(it)
		AudioManager.sfx("bau")
		EventBus.hp_heroi_mudou.emit(-1.0, GameState.hp_max())
		_preencher())
	linha.add_child(b)
	return p

func _lista_materiais() -> void:
	for cat in ReceitaDB.CATEGORIAS:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		var icone := Inventario_IconeItem.new()
		icone.tipo = "material"
		icone.cor = _cor_categoria(str(cat))
		icone.custom_minimum_size = Vector2(40, 40)
		linha.add_child(icone)
		var nome := UITema.corpo(str(ReceitaDB.CATEGORIAS[cat]), 22)
		nome.custom_minimum_size = Vector2(320, 0)
		linha.add_child(nome)
		linha.add_child(UITema.corpo("x%d" % ReceitaDB.contar_material(str(cat)),
			22, UITema.DOURADO.darkened(0.3)))
		lista.add_child(linha)
	lista.add_child(UITema.filete())
	lista.add_child(UITema.corpo(
		"Sucata vem de cavaleiros, couro de goblins, osso de ratos e escama de dragões.",
		18, UITema.TINTA_CLARA))

func _cor_categoria(cat: String) -> Color:
	match cat:
		"couro": return Color("8a5a32")
		"osso": return Color("e0d8c0")
		"cristal": return Color("7fd8e8")
		"escama": return Color("3e7a5e")
	return Color("9aa0a6")

func _mostrar_detalhe() -> void:
	for f in detalhe.get_children():
		f.queue_free()
	if aba != "forjar" or receita_sel == "":
		detalhe.add_child(UITema.titulo("Prévia", 26))
		detalhe.add_child(UITema.corpo("Escolha uma receita para ver o resultado.",
			20, UITema.TINTA_CLARA))
		return
	var r := ReceitaDB.definicao(receita_sel)
	var previa := ReceitaDB.previa(receita_sel)
	detalhe.add_child(UITema.titulo("Prévia", 26))
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", UITema.moldura_retrato())
	moldura.custom_minimum_size = Vector2(0, 150)
	detalhe.add_child(moldura)
	var icone := Inventario_IconeItem.new()
	icone.tipo = str(r["tipo"])
	icone.cor = ItemDB.CORES_RARIDADE[int(r.get("raridade", 0))]
	moldura.add_child(icone)
	detalhe.add_child(UITema.titulo(str(r["nome"]), 24,
		ItemDB.CORES_RARIDADE[int(r.get("raridade", 0))].darkened(0.3)))
	detalhe.add_child(UITema.corpo(ItemDB.desc(previa), 19))
	detalhe.add_child(UITema.filete())
	var motivo := ReceitaDB.impedimento(receita_sel)
	if motivo.is_empty():
		var b := UITema.botao("Forjar")
		b.pressed.connect(func():
			var item := ReceitaDB.forjar(receita_sel)
			if not item.is_empty():
				EventBus.toast.emit("Forjado: %s" % str(item.get("nome", "")),
					UITema.DOURADO)
			_preencher())
		detalhe.add_child(b)
	else:
		detalhe.add_child(UITema.corpo(motivo, 19, UITema.SANGUE))
		var b := UITema.botao("Forjar")
		b.disabled = true
		detalhe.add_child(b)

## Reaproveita o ícone vetorial da mochila, para os dois ficarem iguais.
class Inventario_IconeItem extends Control:
	var tipo := "arma"
	var cor := Color.WHITE

	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		var escuro := cor.darkened(0.45)
		match tipo:
			"arma":
				draw_line(c + Vector2(-r * 0.5, r * 0.8), c + Vector2(r * 0.55, -r * 0.9),
					cor, r * 0.28)
				draw_line(c + Vector2(-r * 0.75, r * 0.25), c + Vector2(-r * 0.05, r * 0.95),
					escuro, r * 0.24)
			"torso":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.75, -r * 0.6), c + Vector2(r * 0.75, -r * 0.6),
					c + Vector2(r * 0.55, r * 0.85), c + Vector2(-r * 0.55, r * 0.85)]), cor)
				draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.85), escuro, 3.0)
			"elmo":
				draw_circle(c + Vector2(0, -r * 0.1), r * 0.75, cor)
				draw_rect(Rect2(c + Vector2(-r * 0.28, -r * 0.28),
					Vector2(r * 0.56, r * 0.5)), escuro)
			"escudo":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.7, -r * 0.75), c + Vector2(r * 0.7, -r * 0.75),
					c + Vector2(r * 0.55, r * 0.35), c + Vector2(0, r * 0.95),
					c + Vector2(-r * 0.55, r * 0.35)]), cor)
			"pocao":
				draw_circle(c + Vector2(0, r * 0.25), r * 0.6, cor)
				draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.9),
					Vector2(r * 0.4, r * 0.6)), escuro)
			_:
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -r * 0.85), c + Vector2(r * 0.8, 0),
					c + Vector2(0, r * 0.85), c + Vector2(-r * 0.8, 0)]), cor)

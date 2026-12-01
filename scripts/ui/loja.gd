extends Control
## Loja do Mercador Tobi: compra de consumível, venda de equipamento e
## **compra de material colhido** (ordem do Pai, 2026-08-26: o que se derruba na
## floresta tem de ser vendido na cidade).

const TAM := Vector2(1040, 760)

var lbl_titulo: Label
var lista_materiais: VBoxContainer
var grade: GridContainer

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
	topo.add_child(UITema.titulo("Mercador Tobi", 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_titulo = UITema.corpo("", 22, UITema.DOURADO.darkened(0.3))
	topo.add_child(lbl_titulo)
	col.add_child(UITema.filete())

	# ---------------- comprar ----------------
	col.add_child(UITema.titulo("Comprar", 26))
	var compra := HFlowContainer.new()
	compra.add_theme_constant_override("h_separation", 8)
	compra.add_theme_constant_override("v_separation", 8)
	col.add_child(compra)
	var b_pocao := UITema.botao("Poção de Vida — 30 ouro", 300)
	b_pocao.pressed.connect(func():
		if GameState.ouro < 30:
			EventBus.toast.emit("Faltam %d de ouro." % (30 - GameState.ouro),
				UITema.SANGUE)
			return
		GameState.ganhar_ouro(-30)
		GameState.pocoes += 1
		EventBus.pocoes_mudou.emit(GameState.pocoes)
		AudioManager.sfx("coin")
		_atualizar())
	compra.add_child(b_pocao)
	var b_sucata := UITema.botao("Sucata — 20 ouro", 300)
	b_sucata.pressed.connect(func():
		if GameState.ouro < 20:
			EventBus.toast.emit("Faltam %d de ouro." % (20 - GameState.ouro),
				UITema.SANGUE)
			return
		GameState.ganhar_ouro(-20)
		InventoryManager.adicionar(ReceitaDB.material("sucata", 1))
		AudioManager.sfx("coin")
		_atualizar())
	compra.add_child(b_sucata)

	col.add_child(UITema.filete())

	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 18)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)

	var util := UIManager.area_util()
	var largura_mat: float = clampf(util.x * 0.36, 260.0, 400.0)

	# ---------------- vender material colhido ----------------
	var caixa_mat := VBoxContainer.new()
	caixa_mat.custom_minimum_size = Vector2(largura_mat, 0)
	caixa_mat.add_theme_constant_override("separation", 6)
	meio.add_child(caixa_mat)
	caixa_mat.add_child(UITema.titulo("Vender material", 24))
	var rolagem_mat := ScrollContainer.new()
	rolagem_mat.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_mat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem_mat.custom_minimum_size = Vector2(largura_mat,
		clampf(util.y - 340.0, 180.0, 360.0))
	caixa_mat.add_child(rolagem_mat)
	lista_materiais = VBoxContainer.new()
	lista_materiais.custom_minimum_size = Vector2(largura_mat - 16.0, 0)
	lista_materiais.add_theme_constant_override("separation", 6)
	rolagem_mat.add_child(lista_materiais)

	# ---------------- vender equipamento ----------------
	var caixa_eq := VBoxContainer.new()
	caixa_eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_eq.add_theme_constant_override("separation", 6)
	meio.add_child(caixa_eq)
	caixa_eq.add_child(UITema.titulo("Vender equipamento", 24))
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.custom_minimum_size = Vector2(0, clampf(util.y - 340.0, 180.0, 360.0))
	caixa_eq.add_child(rolagem)
	grade = GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	rolagem.add_child(grade)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(rodape)
	var fechar := UITema.botao("Fechar", 220)
	fechar.pressed.connect(func(): UIManager.fechar_tela("loja"))
	rodape.add_child(fechar)

	EventBus.ouro_mudou.connect(func(_o): _atualizar_titulo())
	_atualizar()
	fechar.grab_focus()

func _atualizar_titulo() -> void:
	if lbl_titulo:
		lbl_titulo.text = "Ouro %d   ·   Poções %d" % [GameState.ouro, GameState.pocoes]

func _atualizar() -> void:
	_atualizar_titulo()
	_preencher_materiais()
	_preencher_equipamento()

# ------------------------------------------------------------- materiais

func _preencher_materiais() -> void:
	for f in lista_materiais.get_children():
		f.queue_free()
	var algum := false
	for cat in ReceitaDB.CATEGORIAS:
		var qtd := ReceitaDB.contar_material(str(cat))
		if qtd <= 0:
			continue
		algum = true
		lista_materiais.add_child(_linha_material(str(cat), qtd))
	if not algum:
		lista_materiais.add_child(UITema.corpo(
			"Nada para vender. Derrube árvore na floresta e traga a madeira.",
			19, UITema.TINTA_CLARA))

func _linha_material(categoria: String, qtd: int) -> PanelContainer:
	var preco := ReceitaDB.preco_material(categoria)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITema.celula("normal"))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	p.add_child(linha)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(col)
	col.add_child(UITema.corpo("%s  x%d" % [ReceitaDB.CATEGORIAS[categoria], qtd],
		21, UITema.PERGAMINHO))
	col.add_child(UITema.corpo("%d ouro cada" % preco, 18, UITema.DOURADO))
	var b1 := UITema.botao("Vender 1", 130)
	b1.pressed.connect(_vender_material.bind(categoria, 1))
	linha.add_child(b1)
	var bt := UITema.botao("Tudo", 110)
	bt.pressed.connect(_vender_material.bind(categoria, qtd))
	linha.add_child(bt)
	return p

func _vender_material(categoria: String, quantidade: int) -> void:
	var tem := ReceitaDB.contar_material(categoria)
	var vender: int = mini(quantidade, tem)
	if vender <= 0:
		EventBus.toast.emit("Você não tem esse material.", UITema.SANGUE)
		return
	if not ReceitaDB.gastar_material(categoria, vender):
		return
	var total := vender * ReceitaDB.preco_material(categoria)
	GameState.ganhar_ouro(total)
	AudioManager.sfx("coin")
	EventBus.toast.emit("Vendeu %d %s por %d ouro." % [vender,
		ReceitaDB.CATEGORIAS.get(categoria, categoria), total], UITema.DOURADO)
	_atualizar()

# ---------------------------------------------------------- equipamento

func _preencher_equipamento() -> void:
	for f in grade.get_children():
		f.queue_free()
	var algum := false
	for i in InventoryManager.TAM:
		var it = InventoryManager.mochila[i]
		if it == null or str(it.get("tipo", "")) in ["pocao", "material"]:
			continue
		algum = true
		grade.add_child(_slot_venda(i, it))
	if not algum:
		grade.add_child(UITema.corpo("Nenhum equipamento na mochila.", 19,
			UITema.TINTA_CLARA))

func _slot_venda(i: int, it: Dictionary) -> Button:
	var b := UITema.botao("%s\n%d ouro" % [str(it.get("nome", "")),
		ItemDB.valor_venda(it)], 0)
	b.custom_minimum_size = Vector2(180, 78)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color",
		ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))])
	b.tooltip_text = "%s\n%s" % [str(it.get("nome", "")), ItemDB.desc(it)]
	b.pressed.connect(func():
		GameState.ganhar_ouro(ItemDB.valor_venda(it))
		InventoryManager.remover(i)
		AudioManager.sfx("coin")
		EventBus.toast.emit("Vendeu %s." % str(it.get("nome", "")), UITema.DOURADO)
		_atualizar())
	return b

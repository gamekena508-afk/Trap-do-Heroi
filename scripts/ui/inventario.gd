extends Control
## Mochila: grade com ícones desenhados, filtros, ordenação, capacidade,
## comparação com o equipado, favoritos e atribuição à hotbar.

const TAM_PAINEL := Vector2(1150, 780)
const LADO_CELULA := 84.0
const VAO_CELULA := 8.0
const COLUNAS := 6
const LINHAS_VISIVEIS := 5
const ALTURA_FIXA := 300.0   ## título, filtros, rodapé
const FILTROS := ["tudo", "arma", "torso", "elmo", "escudo", "pocao", "material"]

var filtro := "tudo"
var ordem := "raridade"
var selecionado := -1
var grade: GridContainer
var painel_detalhe: VBoxContainer
var lbl_capacidade: Label

func _ready() -> void:
	UIManager.preencher_viewport(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho(20))
	UIManager.centralizar(painel, TAM_PAINEL)
	add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	col.add_child(topo)
	topo.add_child(UITema.titulo("Mochila", 34))
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	lbl_capacidade = UITema.corpo("", 21, UITema.TINTA_CLARA)
	topo.add_child(lbl_capacidade)
	col.add_child(UITema.filete())

	# HFlow em vez de HBox: sete filtros + botão de ordenar somam mais de 1232 px
	# e empurravam a largura do painel inteiro para fora da tela em 1280x720.
	var barra := HFlowContainer.new()
	barra.add_theme_constant_override("h_separation", 6)
	barra.add_theme_constant_override("v_separation", 6)
	col.add_child(barra)
	for f in FILTROS:
		var b := UITema.botao(_rotulo_filtro(f))
		b.pressed.connect(func():
			filtro = f
			_preencher())
		barra.add_child(b)
	var espaco2 := Control.new()
	espaco2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(espaco2)
	var ord_btn := UITema.botao("Ordenar: raridade")
	ord_btn.pressed.connect(func():
		ordem = "nome" if ordem == "raridade" else "raridade"
		ord_btn.text = "Ordenar: %s" % ordem
		_preencher())
	barra.add_child(ord_btn)

	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 18)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)

	# Larguras proporcionais: `custom_minimum_size` é MÍNIMO, então colunas
	# fixas somando 1292 px faziam o painel estourar a tela de 1280 mesmo com o
	# tamanho externo limitado (`tests/provas/ui/inventario_1280x720.png`).
	var util := UIManager.area_util()
	var passo_col := LADO_CELULA + VAO_CELULA
	var largura_esq: float = clampf(util.x * 0.26, 210.0, 330.0)
	var largura_det: float = clampf(util.x * 0.24, 200.0, 340.0)
	var sobra: float = util.x - largura_esq - largura_det - 90.0
	var colunas: int = clampi(int(sobra / passo_col), 3, COLUNAS)

	# equipado + status, com rolagem própria: em 720 de altura a coluna
	# ultrapassava o painel e o rodapé sumia.
	var rolagem_esq := ScrollContainer.new()
	rolagem_esq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_esq.custom_minimum_size = Vector2(largura_esq, 0)
	rolagem_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(rolagem_esq)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(largura_esq - 14.0, 0)
	esq.add_theme_constant_override("separation", 8)
	rolagem_esq.add_child(esq)
	esq.add_child(UITema.titulo("Equipado", 26))
	for slot in ["arma", "torso", "elmo", "escudo"]:
		esq.add_child(_cartao_equipado(slot))
	esq.add_child(UITema.filete())
	esq.add_child(UITema.titulo("Atributos", 26))
	for linha in _linhas_status():
		esq.add_child(UITema.corpo(linha, 20))

	# grade
	var centro := VBoxContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.add_child(centro)
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Altura múltipla exata do passo da linha: sem isso a última linha aparecia
	# cortada pela metade na borda da área de rolagem.
	var passo := LADO_CELULA + VAO_CELULA
	# Quantas linhas realmente cabem nesta tela, no mínimo duas.
	var disponivel: float = UIManager.area_util().y - ALTURA_FIXA
	var linhas: int = clampi(int(disponivel / passo), 2, LINHAS_VISIVEIS)
	rolagem.custom_minimum_size = Vector2(
		colunas * passo + 14.0, linhas * passo - VAO_CELULA)
	centro.add_child(rolagem)
	grade = GridContainer.new()
	grade.columns = colunas
	grade.add_theme_constant_override("h_separation", int(VAO_CELULA))
	grade.add_theme_constant_override("v_separation", int(VAO_CELULA))
	rolagem.add_child(grade)

	# detalhe do item selecionado
	var rolagem_det := ScrollContainer.new()
	rolagem_det.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_det.custom_minimum_size = Vector2(largura_det, 0)
	rolagem_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(rolagem_det)
	painel_detalhe = VBoxContainer.new()
	painel_detalhe.custom_minimum_size = Vector2(largura_det - 14.0, 0)
	painel_detalhe.add_theme_constant_override("separation", 6)
	rolagem_det.add_child(painel_detalhe)

	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 10)
	col.add_child(rodape)
	rodape.add_child(UITema.corpo(
		"Clique usa ou equipa  ·  botão direito favorita  ·  1 2 3 põe na hotbar",
		18, UITema.TINTA_CLARA))
	var espaco3 := Control.new()
	espaco3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rodape.add_child(espaco3)
	var fechar := UITema.botao("Fechar  [Tab]", 220)
	fechar.pressed.connect(func(): UIManager.fechar_tela("inventario"))
	rodape.add_child(fechar)

	_preencher()
	# Já abre com um item escolhido: a coluna de detalhe vazia deixava um
	# campo creme enorme sem informação nenhuma.
	var primeiros := _indices_visiveis()
	selecionado = int(primeiros[0]) if primeiros.size() > 0 else -1
	_mostrar_detalhe(selecionado)
	fechar.grab_focus()

## Rótulo curto: "Poção de Vida" e "Material de Forja" não cabem numa fila.
const ROTULO_CURTO := {
	"tudo": "Tudo", "arma": "Espada", "torso": "Armadura", "elmo": "Elmo",
	"escudo": "Escudo", "pocao": "Poção", "material": "Material",
}

func _rotulo_filtro(f: String) -> String:
	return str(ROTULO_CURTO.get(f, ItemDB.nome_tipo(f)))

func _linhas_status() -> Array:
	var dano := GameState.dano_base() * InventoryManager.mult_dano()
	return [
		"HP máximo: %d" % GameState.hp_max(),
		"Dano: %.1f" % dano,
		"Redução de dano: %d%%" % int(InventoryManager.reducao_dano() * 100),
		"Ouro extra por abate: %d" % InventoryManager.ouro_extra_por_kill(),
		"Ouro: %d" % GameState.ouro,
	]

# ------------------------------------------------------------------- grade

## Devolve os índices na ordem de exibição. Slot vazio entra como -1 para a
## grade manter o tamanho da mochila — sem isso o painel ficava com um vazio
## enorme quando havia poucos itens.
func _indices_visiveis() -> Array:
	var lista: Array = []
	for i in InventoryManager.TAM:
		var it = InventoryManager.mochila[i]
		if it == null:
			continue
		if filtro != "tudo" and str(it.get("tipo", "")) != filtro:
			continue
		lista.append(i)
	if ordem == "raridade":
		lista.sort_custom(func(a, b):
			return int(InventoryManager.mochila[a].get("raridade", 0)) \
				> int(InventoryManager.mochila[b].get("raridade", 0)))
	else:
		lista.sort_custom(func(a, b):
			return str(InventoryManager.mochila[a].get("nome", "")) \
				< str(InventoryManager.mochila[b].get("nome", "")))
	return lista

func _preencher() -> void:
	for f in grade.get_children():
		f.queue_free()
	var visiveis := _indices_visiveis()
	for i in visiveis:
		grade.add_child(_celula(i))
	if visiveis.is_empty():
		# Estado vazio explícito: a grade fica só com molduras apagadas e o
		# rótulo de capacidade explica o filtro.
		lbl_capacidade.text = "Nada em \"%s\"" % _rotulo_filtro(filtro)
		for i in 10:
			grade.add_child(_celula_vazia())
		return
	# Completa a grade com os espaços livres até o tamanho da mochila: a
	# capacidade vira informação visual e o painel não fica com campo vazio.
	for i in maxi(InventoryManager.TAM - visiveis.size(), 0):
		grade.add_child(_celula_vazia())
	var livres := InventoryManager.espacos_livres()
	lbl_capacidade.text = "%d / %d ocupados%s" % [
		InventoryManager.TAM - livres, InventoryManager.TAM,
		"   ·   CHEIA" if livres == 0 else ""]
	lbl_capacidade.add_theme_color_override("font_color",
		UITema.SANGUE if livres == 0 else UITema.TINTA_CLARA)

## Slot livre: mesma célula, sem item, sem clique.
func _celula_vazia() -> Control:
	var c := CelulaVazia.new()
	c.custom_minimum_size = Vector2(LADO_CELULA, LADO_CELULA)
	return c

func _celula(i: int) -> Control:
	var c := CelulaItem.new()
	c.indice = i
	c.custom_minimum_size = Vector2(LADO_CELULA, LADO_CELULA)
	c.selecionado_ref = func(): return selecionado
	c.ao_clicar = func(botao):
		match botao:
			MOUSE_BUTTON_LEFT:
				selecionado = i
				_mostrar_detalhe(i)
			MOUSE_BUTTON_RIGHT:
				InventoryManager.alternar_favorito(i)
				_preencher()
	return c

func _mostrar_detalhe(i: int) -> void:
	for f in painel_detalhe.get_children():
		f.queue_free()
	if i < 0 or InventoryManager.mochila[i] == null:
		painel_detalhe.add_child(UITema.titulo("Detalhe", 26))
		painel_detalhe.add_child(UITema.corpo("Selecione um item.", 20,
			UITema.TINTA_CLARA))
		return
	var it: Dictionary = InventoryManager.mochila[i]
	painel_detalhe.add_child(UITema.titulo(str(it.get("nome", "Item")), 24,
		ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))].darkened(0.25)))
	painel_detalhe.add_child(UITema.corpo(ItemDB.desc(it), 19))
	painel_detalhe.add_child(UITema.corpo("Valor de venda: %d" % ItemDB.valor_venda(it),
		18, UITema.TINTA_CLARA))
	# comparação com o que está vestido
	var comparacao := InventoryManager.comparar_com_equipado(it)
	if comparacao.size() > 0:
		painel_detalhe.add_child(UITema.filete())
		painel_detalhe.add_child(UITema.titulo("Comparado ao equipado", 20))
		for linha in comparacao:
			var delta := float(linha["delta"])
			var sinal := "+" if delta > 0.0 else ""
			var cor := UITema.VERDE if delta > 0.0 else \
				(UITema.SANGUE if delta < 0.0 else UITema.TINTA_CLARA)
			painel_detalhe.add_child(UITema.corpo(
				"%s: %s%.0f" % [_nome_stat(str(linha["chave"])), sinal, delta], 19, cor))
	painel_detalhe.add_child(UITema.filete())
	var acoes := VBoxContainer.new()
	acoes.add_theme_constant_override("separation", 6)
	painel_detalhe.add_child(acoes)
	var tipo := str(it.get("tipo", ""))
	if tipo in ["arma", "torso", "elmo", "escudo"]:
		var b := UITema.botao("Equipar")
		b.pressed.connect(func():
			InventoryManager.equipar(i)
			var h = get_tree().get_first_node_in_group("heroi")
			if h:
				h.atualizar_visual_equipamento()
			AudioManager.sfx("bau")
			_reabrir())
		acoes.add_child(b)
	else:
		var b := UITema.botao("Usar")
		b.pressed.connect(func():
			if tipo == "pocao":
				GameState.pocoes += 1
				EventBus.pocoes_mudou.emit(GameState.pocoes)
			InventoryManager.consumir(i)
			AudioManager.sfx("click")
			_reabrir())
		acoes.add_child(b)
	for slot in InventoryManager.HOTBAR_TAM:
		var b := UITema.botao("Pôr no slot %d" % (slot + 1))
		b.pressed.connect(func():
			InventoryManager.definir_hotbar(slot, i)
			EventBus.toast.emit("Item no slot %d" % (slot + 1), UITema.DOURADO))
		acoes.add_child(b)

func _nome_stat(chave: String) -> String:
	match chave:
		"dano_pct": return "Dano"
		"hp": return "HP"
		"reducao_pct": return "Redução"
		"ouro_extra": return "Ouro/abate"
	return chave

func _cartao_equipado(slot: String) -> PanelContainer:
	var p := PanelContainer.new()
	var it = InventoryManager.equipado[slot]
	var estado := "equipado" if it != null else "bloqueado"
	p.add_theme_stylebox_override("panel", UITema.celula(estado))
	p.custom_minimum_size = Vector2(0, 62)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	p.add_child(linha)
	var icone := IconeItem.new()
	icone.tipo = slot
	icone.cor = ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))] if it != null \
		else Color("6d5c40")
	icone.custom_minimum_size = Vector2(48, 48)
	linha.add_child(icone)
	var texto := "%s\n—" % ItemDB.nome_tipo(slot)
	if it != null:
		texto = "%s\n%s" % [str(it.get("nome", "")), ItemDB.desc(it)]
	var l := UITema.corpo(texto, 17, UITema.PERGAMINHO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(l)
	return p

func _reabrir() -> void:
	UIManager.fechar_tela("inventario")
	UIManager.abrir("inventario")

func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey) or not evento.pressed or selecionado < 0:
		return
	var tecla := (evento as InputEventKey).physical_keycode
	if tecla >= KEY_1 and tecla <= KEY_3:
		InventoryManager.definir_hotbar(tecla - KEY_1, selecionado)
		EventBus.toast.emit("Item no slot %d" % (tecla - KEY_1 + 1), UITema.DOURADO)
		get_viewport().set_input_as_handled()

# ----------------------------------------------------------------- ícones

## Ícone vetorial por tipo de item, em vez de sigla de texto.
class IconeItem extends Control:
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
			"material":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -r * 0.85), c + Vector2(r * 0.8, 0),
					c + Vector2(0, r * 0.85), c + Vector2(-r * 0.8, 0)]), cor)
			_:
				draw_circle(c, r * 0.6, cor)

## Célula clicável da grade, com estado visual e tooltip consistente.
class CelulaItem extends Control:
	var indice := 0
	var ao_clicar: Callable
	var selecionado_ref: Callable
	var _icone: IconeItem

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var it = InventoryManager.mochila[indice]
		_icone = IconeItem.new()
		_icone.tipo = str(it.get("tipo", "")) if it != null else ""
		_icone.cor = ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))] if it != null \
			else Color("6d5c40")
		_icone.set_anchors_preset(Control.PRESET_FULL_RECT)
		_icone.offset_left = 18
		_icone.offset_top = 14
		_icone.offset_right = -18
		_icone.offset_bottom = -26
		_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icone)
		if it != null:
			tooltip_text = "%s\n%s\nVenda: %d" % [str(it.get("nome", "")),
				ItemDB.desc(it), ItemDB.valor_venda(it)]

	func _gui_input(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.pressed and ao_clicar.is_valid():
			ao_clicar.call((evento as InputEventMouseButton).button_index)
			queue_redraw()

	func _draw() -> void:
		var it = InventoryManager.mochila[indice]
		var estado := "normal"
		if it == null:
			estado = "bloqueado"
		elif InventoryManager.favoritos.has(int(it.get("id", -1))):
			estado = "favorito"
		elif InventoryManager.equipado.get(str(it.get("tipo", "")), null) == it:
			estado = "equipado"
		if selecionado_ref.is_valid() and int(selecionado_ref.call()) == indice:
			estado = "equipado"
		draw_style_box(UITema.celula(estado), Rect2(Vector2.ZERO, size))
		if it == null:
			return
		var qtd := int(it.get("qtd", 1))
		if qtd > 1:
			# Ancorado à direita DENTRO da célula: "x21" saía pela borda.
			var texto := "x%d" % qtd
			var largura := ThemeDB.fallback_font.get_string_size(texto,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string(ThemeDB.fallback_font,
				Vector2(size.x - largura - 8.0, size.y - 10.0), texto,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UITema.PERGAMINHO)
		if int(it.get("nivel_up", 0)) > 0:
			draw_string(ThemeDB.fallback_font, Vector2(7, 20),
				"+%d" % int(it["nivel_up"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
				UITema.DOURADO)


## Célula de slot livre: só a moldura, sem interação.
class CelulaVazia extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sb := UITema.celula("bloqueado")
		sb.bg_color = Color(0.08, 0.07, 0.06, 0.55)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))

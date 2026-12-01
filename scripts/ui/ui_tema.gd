class_name UITema
extends RefCounted
## Sistema visual único da interface: pergaminho, madeira e metal.
##
## Antes cada tela inventava o próprio painel escuro com borda colorida, o que
## dava aparência de overlay de debug. Tudo passa por aqui.

const PERGAMINHO := Color("e9dcbd")
const PERGAMINHO_ESCURO := Color("d3c39d")
const MADEIRA := Color("4b3524")
const MADEIRA_CLARA := Color("7a583a")
const METAL := Color("b9a06a")
const TINTA := Color("3a2a1c")
const TINTA_CLARA := Color("6a5540")
const DOURADO := Color("e8b23a")
const SANGUE := Color("b23a34")
const VERDE := Color("6f9e46")
const AZUL := Color("4a7fc1")
const ESCURO := Color(0.07, 0.06, 0.05, 0.86)

# ------------------------------------------------------------------ painéis

## Painel principal de leitura: fundo de pergaminho com moldura de madeira.
static func painel_pergaminho(margem: int = 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PERGAMINHO
	sb.border_color = MADEIRA
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = margem
	sb.content_margin_right = margem
	sb.content_margin_top = margem
	sb.content_margin_bottom = margem
	return sb

## Painel de HUD: escuro translúcido com fio de metal, para não brigar com a
## leitura do jogo por trás.
static func painel_hud(detalhe: Color = METAL, margem: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = ESCURO
	sb.border_color = detalhe
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.content_margin_left = margem
	sb.content_margin_right = margem
	sb.content_margin_top = margem * 2 / 3
	sb.content_margin_bottom = margem * 2 / 3
	return sb

static func painel_madeira(margem: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = MADEIRA
	sb.border_color = METAL
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = margem
	sb.content_margin_right = margem
	sb.content_margin_top = margem
	sb.content_margin_bottom = margem
	return sb

static func moldura_retrato() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2b2018")
	sb.border_color = METAL
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

## Célula da hotbar / inventário, com estado.
static func celula(estado: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.09, 0.07, 0.90)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(3)
	match estado:
		"equipado":
			sb.border_color = DOURADO
		"novo":
			sb.border_color = VERDE
		"bloqueado":
			sb.border_color = Color("5a5048")
			sb.bg_color = Color(0.06, 0.05, 0.05, 0.9)
		"favorito":
			sb.border_color = AZUL
		"erro":
			sb.border_color = SANGUE
		_:
			sb.border_color = Color("6d5c40")
	return sb

# ------------------------------------------------------------------- texto

static func titulo(texto: String, tam: int = 32, cor: Color = TINTA) -> Label:
	return _label(texto, tam, cor, 0)

static func corpo(texto: String, tam: int = 22, cor: Color = TINTA) -> Label:
	return _label(texto, tam, cor, 0)

## Texto sobre o mundo 3D precisa de contorno para continuar legível.
static func hud_texto(texto: String, tam: int = 24, cor: Color = PERGAMINHO) -> Label:
	return _label(texto, tam, cor, 6)

static func _label(texto: String, tam: int, cor: Color, contorno: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if contorno > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# ------------------------------------------------------------------ botões

static func botao(texto: String, largura: float = 0.0) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", PERGAMINHO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", DOURADO)
	b.add_theme_color_override("font_disabled_color", Color("8a7f70"))
	b.add_theme_color_override("font_focus_color", DOURADO)
	b.add_theme_stylebox_override("normal", _botao_estilo(MADEIRA, METAL))
	b.add_theme_stylebox_override("hover", _botao_estilo(MADEIRA_CLARA, DOURADO))
	b.add_theme_stylebox_override("pressed", _botao_estilo(MADEIRA.darkened(0.3), DOURADO))
	b.add_theme_stylebox_override("focus", _botao_estilo(MADEIRA_CLARA, DOURADO, 4))
	b.add_theme_stylebox_override("disabled", _botao_estilo(Color("3a3229"), Color("5a5048")))
	if largura > 0.0:
		b.custom_minimum_size = Vector2(largura, 46)
	else:
		b.custom_minimum_size = Vector2(0, 42)
	# Foco visível: sem uma borda de foco, quem navega por teclado ou controle
	# não vê onde está. O estilo de foco reusa o de `hover`, que já existe.
	b.focus_mode = Control.FOCUS_ALL
	if b.has_theme_stylebox("hover"):
		b.add_theme_stylebox_override("focus", b.get_theme_stylebox("hover"))
	return b

static func _botao_estilo(fundo: Color, borda: Color, largura_borda: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.border_color = borda
	sb.set_border_width_all(largura_borda)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

# ------------------------------------------------------------------- barras

static func barra(cor: Color, altura: float = 20.0, largura: float = 260.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(largura, altura)
	p.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.03, 0.85)
	bg.border_color = Color(0, 0, 0, 0.6)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = cor
	fg.set_corner_radius_all(4)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fg)
	return p

## Separador fino de metal, usado entre blocos de uma mesma tela.
## Moldura leve para cartão dentro de painel de pergaminho. `preenchimento` é a
## opacidade do fundo — é o que separa "comprado" de "disponível" sem depender
## só de cor, que some para quem enxerga pouco contraste.
static func moldura(cor: Color, preenchimento: float = 0.12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(cor.r, cor.g, cor.b, preenchimento)
	sb.border_color = cor
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func filete() -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(0, 2)
	var sb := StyleBoxFlat.new()
	sb.bg_color = METAL
	p.add_theme_stylebox_override("panel", sb)
	return p

## Escala de fonte e contraste vindos das opções de acessibilidade.
static func escala_ui() -> float:
	return float(Config.ler("ui_escala", 1.0))

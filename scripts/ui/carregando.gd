extends CanvasLayer
## Tela de carregamento honesta (§20/§37).
##
## MEDIDO em 2026-08-28: o primeiro toque em cada malha custa ~130 ms
## (instanciar o GLTF mais compilar shader), e isso produzia 27 quadros lentos
## no fluxo menu → vila → floresta. Distribuir o aquecimento em quadros melhorou
## a vila e **piorou** a floresta, porque lá ele disputa quadro com a geração de
## chunk.
##
## Esta tela ataca a causa de frente: paga o custo **uma vez, no começo, com o
## jogador olhando uma barra** — que é o único momento em que travar é honesto.
##
## Duas regras que a fazem não mentir:
##
## 1. **A barra mostra o que já aconteceu**, não uma estimativa. Barra que anda
##    sozinha e depois espera é pior que barra nenhuma.
## 2. **Dá para desligar** em Opções. Quem prefere entrar rápido e engolir os
##    engasgos tem esse direito; a escolha é do dono, não minha.

signal terminou

const REGIOES := ["vila", "floresta"]

var _fila: Array = []
var _barra: ProgressBar
var _lbl: Label
var _total := 0
var _feitos := 0
var _t0 := 0

func _ready() -> void:
	layer = 200
	_t0 = Time.get_ticks_usec()
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.045, 0.04, 1.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(520, 0)
	add_child(col)
	var t := UITema.hud_texto("Carvalho", 46, UITema.DOURADO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	_lbl = UITema.hud_texto("preparando…", 18, UITema.PERGAMINHO)
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_lbl)
	_barra = UITema.barra(UITema.DOURADO, 16.0, 520.0)
	col.add_child(_barra)

	for r in REGIOES:
		if AquecimentoFila.ja_aquecida(str(r)):
			continue
		for base in Aquecimento.POR_REGIAO.get(r, []):
			_fila.append(["modelo", base, r])
	for peca in Aquecimento.CENARIO:
		_fila.append(["cenario", peca, ""])
	_total = maxi(_fila.size(), 1)
	if _fila.is_empty():
		_encerrar()
		return
	set_process(true)

func _process(_d: float) -> void:
	if _fila.is_empty():
		_encerrar()
		return
	# UM item por quadro: a tela precisa desenhar entre eles, senão a barra
	# congela e volta a ser uma barra que mente.
	var item: Array = _fila.pop_front()
	_lbl.text = "preparando %s…" % str(item[1])
	if str(item[0]) == "modelo":
		_modelo(str(item[1]))
	else:
		_cenario(str(item[1]))
	_feitos += 1
	_barra.value = float(_feitos) / float(_total) * 100.0

func _modelo(base: String) -> void:
	for caminho in [
		"res://assets/modelos/%s/%s_rigged.glb" % [base, base],
		"res://assets/modelos/%s/%s_rigged_anime.glb" % [base, base],
		"res://assets/modelos/%s/%s.glb" % [base, base],
	]:
		if not ResourceLoader.exists(caminho):
			continue
		Aquecimento._reter(caminho)
		var no := ModelLib.carregar(caminho, 1.8)
		# Visível por um quadro: invisível aquece o recurso mas NÃO o shader, e
		# a compilação de shader é metade do custo.
		no.position = Vector3(0, -0.2, -3.0)
		no.scale = Vector3.ONE * 0.01
		add_child(no)
		var ap := no.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			var esq := no.find_child("Skeleton3D", true, false) as Skeleton3D
			var humano: bool = esq != null and esq.find_bone("hand_r") >= 0
			if humano:
				AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_HUMANOIDE,
					Inimigo.CLIPS_HUMANOIDE)
			else:
				AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_CRIATURA,
					PackedStringArray())
		return

func _cenario(peca: String) -> void:
	if not CenarioLib.tem(peca):
		return
	var dados: Array = CenarioLib.PECAS[peca]
	Aquecimento._reter("%s/%s" % [CenarioLib.PASTA, dados[0]])
	var n := CenarioLib.criar(peca)
	if n:
		n.position = Vector3(0, -0.2, -3.0)
		n.scale = Vector3.ONE * 0.01
		add_child(n)

func _encerrar() -> void:
	set_process(false)
	for r in REGIOES:
		AquecimentoFila._prontas[str(r)] = true
	AquecimentoFila.terminado = true
	var ms := (Time.get_ticks_usec() - _t0) / 1000.0
	print("[carregando] %d itens em %.0f ms" % [_feitos, ms])
	terminou.emit()
	queue_free()

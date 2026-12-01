extends Node
## Cristais protetores e regra de cidade segura.
##
## Enquanto houver cristal aceso, o interior da vila é área segura: monstro não
## entra e a noite não escurece lá dentro do mesmo jeito. Cristal danificado
## apaga, abre uma brecha e dispara o evento de defesa.

signal cristal_danificado(indice: int, integridade: float)
signal cristal_apagado(indice: int)
signal cristal_restaurado(indice: int)
signal seguranca_mudou(segura: bool)
signal abrigo_mudou(abrigado: bool)
signal defesa_iniciada(onda: int)

const INTEGRIDADE_MAXIMA := 100.0

var integridades: Array[float] = []
var abrigado := false
var onda_defesa := 0

var _nos: Array = []
var _segura := true

func registrar(nos: Array) -> void:
	_nos = nos
	if integridades.size() != nos.size():
		integridades.resize(nos.size())
		integridades.fill(INTEGRIDADE_MAXIMA)
	for i in nos.size():
		_aplicar_visual(i)
	_reavaliar()

func limpar() -> void:
	_nos.clear()

## Quantidade de cristais ainda acesos.
func acesos() -> int:
	var n := 0
	for v in integridades:
		if v > 0.0:
			n += 1
	return n

func area_segura() -> bool:
	return acesos() > 0

func danificar(indice: int, valor: float) -> void:
	if indice < 0 or indice >= integridades.size():
		return
	var antes := integridades[indice]
	integridades[indice] = maxf(antes - valor, 0.0)
	_aplicar_visual(indice)
	cristal_danificado.emit(indice, integridades[indice])
	if antes > 0.0 and integridades[indice] <= 0.0:
		cristal_apagado.emit(indice)
		EventBus.toast.emit("Um cristal protetor se apagou!", Color("c9463d"))
		AudioManager.sfx("morte")
	_reavaliar()

func restaurar(indice: int) -> void:
	if indice < 0 or indice >= integridades.size():
		return
	integridades[indice] = INTEGRIDADE_MAXIMA
	_aplicar_visual(indice)
	cristal_restaurado.emit(indice)
	_reavaliar()

func restaurar_todos() -> void:
	for i in integridades.size():
		restaurar(i)

func definir_abrigado(valor: bool) -> void:
	if abrigado == valor:
		return
	abrigado = valor
	abrigo_mudou.emit(valor)

## Monstro só entra na vila quando a proteção caiu.
func monstro_pode_entrar() -> bool:
	return not area_segura()

## Ameaça noturna fora das cidades: multiplica agressividade e spawn.
func fator_ameaca() -> float:
	if abrigado and area_segura():
		return 0.0
	if RelogioMundo.e_noite():
		return 1.0
	if RelogioMundo.fase() == "entardecer" or RelogioMundo.fase() == "amanhecer":
		return 0.45
	return 0.15

func iniciar_defesa() -> void:
	onda_defesa += 1
	defesa_iniciada.emit(onda_defesa)
	EventBus.toast.emit("Defenda Carvalho! Onda %d" % onda_defesa, Color("e8b23a"))

func _reavaliar() -> void:
	var agora := area_segura()
	if agora != _segura:
		_segura = agora
		seguranca_mudou.emit(agora)

func _aplicar_visual(indice: int) -> void:
	if indice >= _nos.size():
		return
	var no = _nos[indice]
	if not is_instance_valid(no):
		return
	var fracao: float = integridades[indice] / INTEGRIDADE_MAXIMA
	var luz := no.get_node_or_null("Luz") as OmniLight3D
	if luz:
		luz.light_energy = 2.4 * fracao
	var corpo := no.get_node_or_null("Corpo") as MeshInstance3D
	if corpo and corpo.material_override is BaseMaterial3D:
		var mat := corpo.material_override as BaseMaterial3D
		# 1.9 estourava para branco ao meio-dia junto com o especular; a casca
		# nova trabalha em 0.55 cheia, então o dano varia dentro dessa faixa.
		mat.emission_energy_multiplier = 0.55 * fracao
		mat.albedo_color = Color("264a5c").lerp(Color("2a262f"), 1.0 - fracao)

func para_dicionario() -> Dictionary:
	return {"integridades": integridades, "onda_defesa": onda_defesa}

func de_dicionario(d: Dictionary) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	var lista = d.get("integridades", null)
	# Migração: save anterior aos cristais não tem o campo.
	if typeof(lista) == TYPE_ARRAY and lista.size() > 0:
		integridades.clear()
		for v in lista:
			integridades.append(float(v))
	onda_defesa = int(d.get("onda_defesa", 0))
	for i in _nos.size():
		_aplicar_visual(i)
	_reavaliar()


## Algum cristal já rachou? A campanha usa isto como virada de ato: a vila
## descobrir que a proteção falha é o que abre a investigação.
func algum_danificado() -> bool:
	for v in integridades:
		if float(v) < INTEGRIDADE_MAXIMA:
			return true
	return false

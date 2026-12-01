extends Node
## Configurações do jogador: vídeo, áudio, controles e acessibilidade.
## Persistem em `user://config.json` e sobrevivem a troca de cena.

signal mudou(chave: String, valor)

const CAMINHO := "user://config.json"
const PADROES := {
	"volume_musica": 0.55,
	"volume_sfx": 0.75,
	"volume_voz": 0.9,
	"sensibilidade": 0.0026,
	"inverter_y": false,
	"ui_escala": 1.0,
	"reduzir_movimento": false,
	"contraste_alto": false,
	"mostrar_relogio": true,
	"mostrar_controles": true,
	"qualidade_sombra": 2,
	"duracao_dia_min": 20.0,
}

var valores := {}

func _ready() -> void:
	valores = PADROES.duplicate(true)
	carregar()

func ler(chave: String, padrao = null):
	if valores.has(chave):
		return valores[chave]
	if PADROES.has(chave):
		return PADROES[chave]
	return padrao

func escrever(chave: String, valor) -> void:
	valores[chave] = valor
	mudou.emit(chave, valor)
	_aplicar(chave, valor)
	salvar()

func restaurar_padroes() -> void:
	for chave in PADROES:
		escrever(chave, PADROES[chave])

func salvar() -> void:
	var f := FileAccess.open(CAMINHO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(valores, "\t"))
		f.close()

func carregar() -> void:
	if not FileAccess.file_exists(CAMINHO):
		_aplicar_tudo()
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	if typeof(d) != TYPE_DICTIONARY:
		_aplicar_tudo()
		return
	# Migração de estado: chave nova em versão nova recebe o padrão.
	for chave in PADROES:
		if typeof(d.get(chave)) == TYPE_NIL:
			d[chave] = PADROES[chave]
	valores = d
	_aplicar_tudo()

func _aplicar_tudo() -> void:
	for chave in valores:
		_aplicar(chave, valores[chave])

func _aplicar(chave: String, valor) -> void:
	match chave:
		"volume_musica":
			if AudioManager:
				AudioManager.volume_musica = float(valor)
		"volume_sfx":
			if AudioManager:
				AudioManager.volume_sfx = float(valor)
		"qualidade_sombra":
			var tamanhos := [1024, 2048, 4096]
			ProjectSettings.set_setting(
				"rendering/lights_and_shadows/directional_shadow/size",
				tamanhos[clampi(int(valor), 0, 2)])
		"duracao_dia_min":
			if RelogioMundo:
				RelogioMundo.duracao_ciclo = maxf(float(valor), 1.0) * 60.0
		"sensibilidade":
			var h = get_tree().get_first_node_in_group("heroi") if get_tree() else null
			if h:
				h.sensibilidade = float(valor)

extends Node
## Voz dos NPCs.
##
## Medido em 2026-08-26: o serviço de voz vivo da máquina é o Voice Forge Studio
## em `http://127.0.0.1:8000` (`POST /synthesize`, resposta RIFF/WAV, ~7,4 s por
## frase curta em RTX 3060). Sete segundos é tempo demais para falar ao vivo, e
## por isso o desenho é: **pré-geração com cache por hash**. A fala só toca
## quando o WAV já existe; a síntese acontece em segundo plano para a próxima vez.
##
## `assets/voz/` guarda o material pré-assado que acompanha o jogo;
## `user://voz_cache/` guarda o que foi gerado nesta máquina.
##
## OmniVoice v3 está em `/home/julianshin/Documentos/automatização/audio-ia/omnivoicev3`
## como pesos, sem servidor: NÃO VERIFICADO como endpoint. Trocar `endpoint`
## aqui é o único ponto de mudança quando ele subir.

signal fala_iniciada(voz: String, hash_texto: String)
signal fala_terminada(voz: String)
signal indisponivel(motivo: String)

const PASTA_EMBUTIDA := "res://assets/voz"
const PASTA_CACHE := "user://voz_cache"
const TEMPO_LIMITE := 25.0
const ESPERA_APOS_FALHA := 60.0

## Voz de referência por persona. Vazio = voz padrão do serviço.
##
## ⚠️ DEFEITO RELATADO pelo Pai em 2026-08-26, jogando: "a voz dos NPC está de
## mulher sendo que a maioria são homens".
##
## MEDIDO: todas as quatro personas apontavam para `""`, ou seja **a voz padrão
## do serviço** — que é feminina. Os 24 WAV pré-assados em `assets/voz/` saíram
## todos dela. Não era bug de código: era tabela vazia.
## MEDIDO em 2026-08-28, no serviço vivo desta máquina:
##   `ss -ltnp` -> `127.0.0.1:8021` (`pocket-tts-openai.py`, rota
##   `POST /v1/audio/speech`, contrato OpenAI), 26 vozes predefinidas.
##   A voz padrão do serviço é **`cosette`** — feminina. Era ela que falava por
##   guarda, mercador, ferreiro e aldeão.
##
## Duas coisas estavam erradas ao mesmo tempo, e uma escondia a outra:
##   1. a tabela mandava `""` (= padrão = cosette);
##   2. `endpoint` apontava para a porta **8000**, que está morta. O jogo nunca
##      gerou voz nenhuma: só tocava os 24 WAV pré-assados, todos em cosette.
##
## Consertar só a tabela não teria mudado nada audível, porque a requisição nem
## saía da máquina.
const VOZES := {
	"guarda": "javert",        ## grave, autoritária
	"mercador": "giovanni",    ## masculina, mais solta
	"ferreiro": "juergen",     ## a mais grave, cabe no anão
	"aldeao": "jean",          ## masculina comum
	"anciã": "vera",
	"elfa": "eponine",
}

## Timbre por persona, aplicado no `pitch_scale` da reprodução.
##
## Isto é **paliativo honesto, não a correção definitiva**: baixar o tom de uma
## voz feminina aproxima do registro masculino mas mexe também nos formantes, e
## um ouvido atento percebe. A correção de verdade é uma voz de referência por
## persona no TTS, o que exige regravar os 24 arquivos — e está anotado como
## pendente, não como feito.
## Com voz masculina de verdade vinda do serviço, o `pitch_scale` deixa de ser
## remendo e vira tempero. Valores perto de 1.0 de propósito: baixar demais em
## cima de uma voz que já é masculina soa cavernoso.
const TOM := {
	"guarda": 0.96,
	"ferreiro": 0.88,   ## anão: um pouco mais grave que os outros
	"aldeao": 1.00,
	"mercador": 0.98,
	"anciã": 1.02,
	"elfa": 1.06,
}

## Porta MEDIDA, não suposta. O 8000 do texto antigo estava morto.
var endpoint := "http://127.0.0.1:8021"
var rota := "/v1/audio/speech"
var habilitado := true
var disponivel := true
var ultimo_motivo := ""

var _player: AudioStreamPlayer
var _http: HTTPRequest
var _fila: Array[Dictionary] = []
var _em_voo := false
var _proxima_tentativa := 0.0
var _hash_atual := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA_CACHE))
	_player = AudioStreamPlayer.new()
	_player.name = "VozPlayer"
	add_child(_player)
	_player.finished.connect(func(): fala_terminada.emit(_hash_atual))
	_http = HTTPRequest.new()
	_http.timeout = TEMPO_LIMITE
	add_child(_http)
	_http.request_completed.connect(_ao_responder)

## Identidade estável da fala: mesma voz + mesmo texto = mesmo arquivo.
## Identidade estável da fala.
##
## ⚠️ ARMADILHA MEDIDA em 2026-08-28: a chave era `persona|texto`. Trocar a voz
## de referência de `cosette` (F0 = 181,8 Hz, feminina) para `javert`
## (F0 = 85,9 Hz) **não mudava a chave**, então os 24 WAV pré-assados em voz
## feminina continuariam sendo encontrados e tocados. O conserto pareceria não
## ter funcionado, e eu ia procurar defeito no lugar errado.
##
## A identidade do áudio é (voz de REFERÊNCIA, texto) — não (persona, texto).
static func chave(voz: String, texto: String) -> String:
	var referencia := str(VOZES.get(voz, voz))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|%s|%s" % [voz, referencia, texto.strip_edges()]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 32)

func caminho_embutido(h: String) -> String:
	return "%s/%s.wav" % [PASTA_EMBUTIDA, h]

func caminho_cache(h: String) -> String:
	return "%s/%s.wav" % [PASTA_CACHE, h]

## Toca a fala se já existir; senão, agenda a geração e devolve falso.
func falar(voz: String, texto: String) -> bool:
	if not habilitado or texto.strip_edges().is_empty():
		return false
	var h := chave(voz, texto)
	_hash_atual = h
	var stream := _carregar(h)
	if stream != null:
		_player.stream = stream
		_player.pitch_scale = float(TOM.get(voz, 1.0))
		_player.volume_db = linear_to_db(maxf(float(Config.ler("volume_voz", 0.9)), 0.0001))
		_player.play()
		fala_iniciada.emit(voz, h)
		return true
	agendar(voz, texto)
	return false

## Coloca a fala na fila de geração sem tocar nada agora.
func agendar(voz: String, texto: String) -> void:
	if not habilitado or texto.strip_edges().is_empty():
		return
	var h := chave(voz, texto)
	if _existe(h):
		return
	for item in _fila:
		if item["hash"] == h:
			return
	_fila.append({"voz": voz, "texto": texto, "hash": h})
	_bombear()

func cancelar() -> void:
	_fila.clear()
	if _player.playing:
		_player.stop()
	if _em_voo:
		_http.cancel_request()
		_em_voo = false

func _existe(h: String) -> bool:
	return ResourceLoader.exists(caminho_embutido(h)) \
		or FileAccess.file_exists(caminho_embutido(h)) \
		or FileAccess.file_exists(caminho_cache(h))

func _carregar(h: String) -> AudioStream:
	# O material embutido passa pelo importador do Godot, então continua
	# existindo numa build exportada; o cache local é lido como bytes crus.
	var embutido := caminho_embutido(h)
	if ResourceLoader.exists(embutido):
		var r := load(embutido)
		if r is AudioStream:
			return r
	for caminho in [embutido, caminho_cache(h)]:
		if FileAccess.file_exists(caminho):
			var s := wav_para_stream(FileAccess.get_file_as_bytes(caminho))
			if s:
				return s
	return null

func _bombear() -> void:
	if _em_voo or _fila.is_empty() or not disponivel:
		return
	if Time.get_ticks_msec() / 1000.0 < _proxima_tentativa:
		return
	var item: Dictionary = _fila[0]
	# Contrato OpenAI do `pocket-tts`: `input` + `voice`, resposta WAV.
	var corpo := JSON.stringify({
		"model": "tts-1",
		"input": item["texto"],
		"voice": VOZES.get(item["voz"], "jean"),
		"response_format": "wav",
	})
	var erro := _http.request(endpoint + rota, ["Content-Type: application/json"],
		HTTPClient.METHOD_POST, corpo)
	if erro != OK:
		_falhar("request() devolveu erro %d" % erro)
		return
	_em_voo = true

func _ao_responder(resultado: int, codigo: int, _headers: PackedStringArray,
		corpo: PackedByteArray) -> void:
	_em_voo = false
	if _fila.is_empty():
		return
	var item: Dictionary = _fila.pop_front()
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or corpo.size() < 64:
		_falhar("resultado=%d http=%d bytes=%d" % [resultado, codigo, corpo.size()])
		return
	if corpo.slice(0, 4).get_string_from_ascii() != "RIFF":
		_falhar("resposta não é WAV (provável recusa do serviço)")
		return
	var f := FileAccess.open(caminho_cache(item["hash"]), FileAccess.WRITE)
	if f:
		f.store_buffer(corpo)
		f.close()
	disponivel = true
	_bombear()

func _falhar(motivo: String) -> void:
	disponivel = false
	ultimo_motivo = motivo
	_proxima_tentativa = Time.get_ticks_msec() / 1000.0 + ESPERA_APOS_FALHA
	indisponivel.emit(motivo)
	push_warning("[voz] indisponível: %s — o jogo segue só com o texto." % motivo)
	# Fallback explícito: o diálogo continua legível sem áudio.
	get_tree().create_timer(ESPERA_APOS_FALHA).timeout.connect(func():
		disponivel = true
		_bombear())

## Converte um WAV PCM em `AudioStreamWAV`, sem depender do importador.
static func wav_para_stream(bytes: PackedByteArray) -> AudioStreamWAV:
	if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var pos := 12
	var canais := 1
	var taxa := 22050
	var bits := 16
	var dados := PackedByteArray()
	while pos + 8 <= bytes.size():
		var id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var tam := bytes.decode_u32(pos + 4)
		var inicio := pos + 8
		if id == "fmt ":
			canais = bytes.decode_u16(inicio + 2)
			taxa = int(bytes.decode_u32(inicio + 4))
			bits = bytes.decode_u16(inicio + 14)
		elif id == "data":
			dados = bytes.slice(inicio, mini(inicio + int(tam), bytes.size()))
			break
		pos = inicio + int(tam) + (int(tam) & 1)
	if dados.is_empty():
		return null
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	s.mix_rate = taxa
	s.stereo = canais >= 2
	s.data = dados
	return s

## Usado pelo pré-assador e pelo teste: quantas falas já existem em disco.
func inventario(linhas: Array) -> Dictionary:
	var existentes := 0
	var faltando: Array[String] = []
	for l in linhas:
		var h := chave(str(l.get("voz", "")), str(l.get("texto", "")))
		if _existe(h):
			existentes += 1
		else:
			faltando.append(h)
	return {"total": linhas.size(), "em_disco": existentes, "faltando": faltando}

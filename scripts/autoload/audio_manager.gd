extends Node
## SFX gerados proceduralmente (sem dependências externas) + música ambiente.

## Trilhas por contexto. Cada uma é um loop harmônico gerado, sem asset externo.
## §34 pedia música por região, combate, chefe, noite e cidade, com transição.
const TRILHAS := {
	"vila":     {"notas": [196.00, 246.94, 293.66], "dur": 4.0, "vol": 0.060},
	"floresta": {"notas": [174.61, 220.00, 261.63], "dur": 5.0, "vol": 0.055},
	"noite":    {"notas": [146.83, 174.61, 220.00], "dur": 6.0, "vol": 0.045},
	"combate":  {"notas": [220.00, 277.18, 329.63, 415.30], "dur": 2.5, "vol": 0.075},
	"chefe":    {"notas": [164.81, 196.00, 233.08, 311.13], "dur": 3.0, "vol": 0.090},
	# §29 pedia mix próprio de chefe. A luta tem três fases, então a trilha tem
	# três camadas: mais notas, ciclo mais curto e volume acima a cada virada.
	"chefe_furia": {"notas": [174.61, 207.65, 246.94, 329.63, 415.30],
		"dur": 2.2, "vol": 0.100},
	"chefe_final": {"notas": [185.00, 220.00, 277.18, 349.23, 466.16, 554.37],
		"dur": 1.6, "vol": 0.112},
	"menu":     {"notas": [261.63, 329.63, 392.00], "dur": 5.5, "vol": 0.055},
}
## Quem manda mais quando dois contextos valem ao mesmo tempo.
const PRIORIDADE := ["chefe_final", "chefe_furia", "chefe", "combate", "noite",
	"floresta", "vila", "menu"]
const CROSSFADE := 1.8
const TEMPO_FORA_DE_COMBATE := 6.0

var streams := {}
var musica: AudioStreamPlayer
var trilhas := {}                    ## nome -> AudioStreamWAV
var trilha_atual := ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _encerrando := false
var volume_sfx := 0.8
var volume_musica := 0.5
var _canal_a: AudioStreamPlayer
var _canal_b: AudioStreamPlayer
var _usando_a := true
var _tw_musica: Tween
var _contextos := {}                 ## contexto -> true
var _t_combate := 0.0

func _ready() -> void:
	_gerar_tudo()
	for nome in TRILHAS:
		var t: Dictionary = TRILHAS[nome]
		trilhas[nome] = _gerar_loop(t["notas"], float(t["dur"]), float(t["vol"]))
	# Dois canais: um toca, o outro entra por cima e o volume cruza.
	_canal_a = _novo_canal("MusicaA")
	_canal_b = _novo_canal("MusicaB")
	musica = _canal_a
	set_process(true)
	EventBus.inimigo_morto.connect(func(_a, _b, _c, _d): _t_combate = TEMPO_FORA_DE_COMBATE)
	EventBus.dano_no_heroi.connect(func(_v): _t_combate = TEMPO_FORA_DE_COMBATE)
	EventBus.boss_ativo.connect(func(_n, _h, _m): definir_contexto("chefe", true))
	EventBus.boss_fase.connect(func(_n, fase, _t):
		# Camada por fase, sem desligar a de baixo: se o chefe some, um único
		# `boss_encerrado` tem de limpar as três.
		definir_contexto("chefe_furia", fase >= 2)
		definir_contexto("chefe_final", fase >= 3))
	EventBus.boss_encerrado.connect(func():
		definir_contexto("chefe", false)
		definir_contexto("chefe_furia", false)
		definir_contexto("chefe_final", false))
	RelogioMundo.fase_mudou.connect(func(fase, _antes):
		definir_contexto("noite", fase == "noite" or fase == "madrugada"))

func _novo_canal(nome: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nome
	p.volume_db = -60.0
	add_child(p)
	return p

func _process(delta: float) -> void:
	if _encerrando:
		return
	if _t_combate > 0.0:
		_t_combate = maxf(_t_combate - delta, 0.0)
		definir_contexto("combate", true)
	elif _contextos.get("combate", false):
		definir_contexto("combate", false)

## Liga ou desliga um contexto; a trilha tocada é a de maior prioridade ativa.
func definir_contexto(nome: String, ativo: bool) -> void:
	if bool(_contextos.get(nome, false)) == ativo:
		return
	_contextos[nome] = ativo
	_reavaliar_trilha()

func _reavaliar_trilha() -> void:
	for nome in PRIORIDADE:
		if bool(_contextos.get(nome, false)):
			tocar_trilha(nome)
			return
	tocar_trilha("")

## Troca a trilha com crossfade real entre os dois canais.
func tocar_trilha(nome: String) -> void:
	if _encerrando or trilha_atual == nome:
		return
	trilha_atual = nome
	var sai: AudioStreamPlayer = _canal_a if _usando_a else _canal_b
	var entra: AudioStreamPlayer = _canal_b if _usando_a else _canal_a
	_usando_a = not _usando_a
	musica = entra
	if _tw_musica:
		_tw_musica.kill()
	_tw_musica = create_tween()
	_tw_musica.set_parallel(true)
	if nome != "" and trilhas.has(nome):
		entra.stream = trilhas[nome]
		entra.volume_db = -60.0
		entra.play()
		_tw_musica.tween_property(entra, "volume_db",
			linear_to_db(maxf(volume_musica * 0.5, 0.0001)), CROSSFADE)
	_tw_musica.tween_property(sai, "volume_db", -60.0, CROSSFADE)
	_tw_musica.chain().tween_callback(func():
		if is_instance_valid(sai) and sai != musica:
			sai.stop())

func _exit_tree() -> void:
	desligar()

func desligar() -> void:
	if _encerrando:
		return
	_encerrando = true
	# Release players before the autoload tree disappears so the audio server can
	# retire its playback handles on a normal frame boundary.
	var players: Array[AudioStreamPlayer] = []
	for child in get_children():
		if child is AudioStreamPlayer:
			players.append(child as AudioStreamPlayer)
	if _tw_musica:
		_tw_musica.kill()
	for p in players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			# Shutdown is synchronous so the audio server does not retain a playback handle.
			p.free()
	_sfx_players.clear()
	musica = null
	_canal_a = null
	_canal_b = null
	trilhas.clear()
	streams.clear()

## Compatibilidade: liga a trilha do contexto atual, ou silencia tudo.
func tocar_musica(liga: bool) -> void:
	if liga:
		_reavaliar_trilha()
	else:
		tocar_trilha("")

func sfx(nome: String) -> void:
	if not streams.has(nome):
		return
	var p := AudioStreamPlayer.new()
	p.stream = streams[nome]
	p.volume_db = linear_to_db(volume_sfx * 0.6)
	add_child(p)
	_sfx_players.append(p)
	p.play()
	p.finished.connect(_on_sfx_finished.bind(p))

func _on_sfx_finished(p: AudioStreamPlayer) -> void:
	_sfx_players.erase(p)
	if is_instance_valid(p):
		p.queue_free()

func _gerar_tudo() -> void:
	streams["click"] = _beep(880.0, 0.06, 0.25)
	streams["hit"] = _ruido(0.12, 0.5)
	streams["swing"] = _ruido(0.08, 0.18)
	streams["coin"] = _arpejo([1318.5, 1568.0], 0.07, 0.3)
	streams["levelup"] = _arpejo([523.25, 659.25, 783.99, 1046.5], 0.11, 0.35)
	streams["bau"] = _arpejo([392.0, 523.25], 0.1, 0.3)
	streams["morte"] = _beep(220.0, 0.5, 0.4, 90.0)
	streams["pocao"] = _arpejo([659.25, 880.0], 0.08, 0.3)
	streams["pulo"] = _beep(520.0, 0.10, 0.18, 780.0)
	streams["pouso"] = _ruido(0.10, 0.32)
	streams["esquiva"] = _ruido(0.14, 0.22)
	streams["passo"] = _ruido(0.05, 0.10)
	streams["bloqueio"] = _beep(300.0, 0.08, 0.3, 200.0)
	# Virada de fase do chefe: rosnado grave descendente, distinto de "morte"
	# porque o jogador precisa saber que a luta piorou, não que acabou.
	streams["boss_fase"] = _beep(140.0, 0.85, 0.45, 62.0)

func _beep(freq: float, dur: float, vol: float, freq_fim: float = -1.0) -> AudioStreamWAV:
	var tax := 22050
	var n := int(dur * tax)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i in n:
		var t := float(i) / float(tax)
		var f := freq if freq_fim < 0.0 else lerpf(freq, freq_fim, t / dur)
		var env := 1.0 - t / dur
		var v := sin(TAU * f * t) * vol * env
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wav(dados, tax)

func _ruido(dur: float, vol: float) -> AudioStreamWAV:
	var tax := 22050
	var n := int(dur * tax)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in n:
		var env := 1.0 - float(i) / float(n)
		var v := rng.randf_range(-1.0, 1.0) * vol * env
		dados.encode_s16(i * 2, int(v * 32767.0))
	return _wav(dados, tax)

func _arpejo(freqs: Array, nota_dur: float, vol: float) -> AudioStreamWAV:
	var tax := 22050
	var total := int(nota_dur * freqs.size() * tax)
	var dados := PackedByteArray()
	dados.resize(total * 2)
	for nota in freqs.size():
		var n := int(nota_dur * tax)
		for i in n:
			var idx := nota * n + i
			var t := float(i) / float(tax)
			var env := 1.0 - t / nota_dur
			var v := sin(TAU * freqs[nota] * t) * vol * env
			dados.encode_s16(idx * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wav(dados, tax)

func _gerar_loop(freqs: Array, dur: float, vol: float) -> AudioStreamWAV:
	var tax := 22050
	var n := int(dur * tax)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i in n:
		var t := float(i) / float(tax)
		var v := 0.0
		for f in freqs:
			v += sin(TAU * f * t)
		v = v / freqs.size() * vol * sin(PI * t / dur)
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := _wav(dados, tax)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

func _wav(dados: PackedByteArray, tax: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = tax
	w.stereo = false
	w.data = dados
	return w

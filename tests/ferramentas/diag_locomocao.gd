class_name DiagLocomocao
extends Node
## Diagnóstico bruto: delta real, rampa de velocidade e trilha de estados.

var _mundo: Node3D
var _heroi: Heroi

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().process_frame
	for hz in [30, 60, 120]:
		await _montar(hz)
		var amostras := []
		Input.action_press("mover_frente")
		var t := 0.0
		var p0 := _heroi.global_position
		for i in hz:
			await get_tree().physics_frame
			t += 1.0 / hz
			if i < 6 or i == hz / 2 or i == hz - 1:
				amostras.append("t=%.3f v=%.3f chao=%s d=%.3f" % [t,
					Vector2(_heroi.velocity.x, _heroi.velocity.z).length(),
					_heroi.is_on_floor(),
					(_heroi.global_position - p0).length()])
		Input.action_release("mover_frente")
		print("[diag] hz=", hz, " delta_fisica=", 1.0 / Engine.physics_ticks_per_second,
			" max_steps=", Engine.max_physics_steps_per_frame)
		for a in amostras:
			print("   ", a)
	await _montar(60)
	print("[diag] clips do heroi: ", _heroi.animation_player.get_animation_list())
	print("[diag] estados da maquina: ", _heroi.anim.estados_ativos.keys())
	print("[diag] duracoes: ", _heroi.anim.duracoes)
	_heroi._saltar()
	for i in 90:
		await get_tree().physics_frame
		print("   pulo t=%.3f estado_jogo=%d estado_anim=%s vy=%.2f y=%.3f chao=%s"
			% [i / 60.0, _heroi._estado, _heroi.anim.estado_atual(),
			_heroi.velocity.y, _heroi.global_position.y, _heroi.is_on_floor()])
		if _heroi.is_on_floor() and i > 20:
			break
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0)

func _montar(hz: int) -> void:
	if is_instance_valid(_mundo):
		_mundo.free()
	Engine.physics_ticks_per_second = hz
	_mundo = Node3D.new()
	get_tree().root.add_child(_mundo)
	get_tree().current_scene = _mundo
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	chao.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(400, 2, 400)
	forma.shape = caixa
	forma.position = Vector3(0, -1, 0)
	chao.add_child(forma)
	_mundo.add_child(chao)
	GameState.nova_partida()
	InventoryManager.resetar()
	_heroi = Heroi.new()
	_heroi.set_script(load("res://scripts/heroi.gd"))
	_mundo.add_child(_heroi)
	_heroi.global_position = Vector3.ZERO
	_heroi.camera_pivo.rotation.y = 0.0
	for i in int(hz * 0.5):
		await get_tree().physics_frame

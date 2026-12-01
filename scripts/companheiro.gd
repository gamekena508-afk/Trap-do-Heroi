extends CharacterBody3D
## Protótipo: corpo e malha herdada, seguimento com colisao, ataque de apoio.
var id: String
var heroi: Node3D
var indice: int
var recarga := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.5
	shape.shape = cap
	shape.position.y = 0.75
	add_child(shape)
	var modelo := ModelLib.carregar("res://assets/modelos/aldeao/aldeao_rigged_anime.glb", 1.8)
	add_child(modelo)
	var nome := Label3D.new()
	nome.text = str(Equipe.CATALOGO[id]["nome"])
	nome.position.y = 2.1
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.font_size = 32
	add_child(nome)
	add_to_group("companheiros")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(heroi) or bool(heroi.get("morto")):
		velocity = Vector3.ZERO
		return
	var offset := Vector3(-1.7 if indice == 0 else 1.7, 0, 2.6)
	var alvo := heroi.global_position + offset
	var direcao := alvo - global_position
	direcao.y = 0.0
	var dist := direcao.length()
	velocity.x = 0.0
	velocity.z = 0.0
	if dist > 0.6:
		var passo := direcao.normalized() * clampf(dist * 2.0, 1.0, 7.0)
		velocity.x = passo.x
		velocity.z = passo.z
		rotation.y = atan2(passo.x, passo.z)
	velocity.y = -0.1 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	recarga = maxf(0.0, recarga - delta)
	if recarga > 0.0:
		return
	var dados: Dictionary = Equipe.CATALOGO[id]
	var melhor: Node3D
	var alcance := float(dados["alcance"])
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(inimigo) or bool(inimigo.get("morto")):
			continue
		if heroi.global_position.distance_to(inimigo.global_position) > 9.0:
			continue
		var d: float = global_position.distance_to(inimigo.global_position)
		if d < alcance:
			melhor = inimigo
			alcance = d
	if melhor != null:
		melhor.call("receber_dano", int(dados["dano"]))
		recarga = 2.0

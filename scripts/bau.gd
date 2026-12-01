class_name Bau
extends Area3D
## Baú de loot: ouro garantido + chance de equipamento. Interação [E].

var aberto := false
var prompt_texto := "Abrir baú"
## Identidade do baú no mundo persistente; vazio = baú avulso, não lembrado.
var chave_persistente := ""

func _ready() -> void:
	add_to_group("interagivel")
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.0, 1.0)
	col.shape = shape
	col.position = Vector3(0, 0.5, 0)
	add_child(col)
	var corpo := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 0.6, 0.8)
	corpo.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6e4a2a")
	corpo.material_override = mat
	corpo.position = Vector3(0, 0.3, 0)
	add_child(corpo)
	_tampa = MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(1.2, 0.25, 0.8)
	_tampa.mesh = tbox
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("5e3d20")
	_tampa.material_override = tmat
	_tampa.position = Vector3(0, 0.72, 0)
	add_child(_tampa)
	# brilho dourado
	var brilho := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.12
	esf.height = 0.24
	brilho.mesh = esf
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("e8b23a")
	bmat.emission_enabled = true
	bmat.emission = Color("e8b23a")
	brilho.material_override = bmat
	brilho.position = Vector3(0, 1.1, 0)
	add_child(brilho)
	var tw := brilho.create_tween().set_loops()
	tw.tween_property(brilho, "position:y", 1.35, 0.8)
	tw.tween_property(brilho, "position:y", 1.1, 0.8)

var _tampa: MeshInstance3D

func interagir() -> void:
	if aberto:
		return
	aberto = true
	prompt_texto = ""
	AudioManager.sfx("bau")
	var tw := create_tween()
	tw.tween_property(_tampa, "rotation:x", deg_to_rad(-100), 0.4)
	tw.parallel().tween_property(_tampa, "position", _tampa.position + Vector3(0, 0.1, -0.4), 0.4)
	# loot
	var ouro := randi_range(20, 60)
	GameState.ganhar_ouro(ouro)
	var msg := "+%d ouro" % ouro
	if randf() < 0.5:
		var tipos := ["arma", "torso", "elmo", "escudo"]
		var item := ItemDB.gerar_item(tipos[randi() % tipos.size()], -1, true)
		InventoryManager.adicionar(item)
		msg += "  ·  %s!" % item["nome"]
	if randf() < 0.6:
		var categorias := ReceitaDB.CATEGORIAS.keys()
		var cat := str(categorias[randi() % categorias.size()])
		var quantos := randi_range(1, 3)
		InventoryManager.adicionar(ReceitaDB.material(cat, quantos))
		msg += "  ·  %s x%d" % [ReceitaDB.CATEGORIAS[cat], quantos]
	if chave_persistente != "":
		# Baú aberto não renasce ao voltar ao chunk.
		MundoPersistente.abrir_bau(chave_persistente)
	Fx.texto_flutuante(global_position, msg, Color("e8b23a"))
	EventBus.toast.emit("Baú aberto! %s" % msg, Color("e8b23a"))

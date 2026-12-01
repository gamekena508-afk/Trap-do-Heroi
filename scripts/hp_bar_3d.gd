class_name HpBar3D
extends Node3D
## Barra de HP 3D simples (fundo vermelho + frente verde, billboard).

var _frente: MeshInstance3D
var _largura := 1.0
var largura := 1.0
var titulo := ""

func _ready() -> void:
	_largura = largura
	var fundo := _quad(Color("c9463d"), 0.02)
	_frente = _quad(Color("7ab648"), 0.03)
	if titulo != "":
		var label := Label3D.new()
		label.name = "Titulo"
		label.text = titulo
		label.font_size = 42
		label.outline_size = 12
		label.modulate = Color("f0e6c8")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = Vector3(0, 0.28, 0)
		add_child(label)

func _quad(cor: Color, z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(_largura, 0.12)
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mi.material_override = mat
	mi.position = Vector3(0, 0, -z)
	add_child(mi)
	return mi

func set_ratio(r: float) -> void:
	r = clampf(r, 0.0, 1.0)
	_frente.scale.x = r
	_frente.position.x = -(1.0 - r) * _largura * 0.5

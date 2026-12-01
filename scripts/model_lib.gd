class_name ModelLib
## Utilitários pra carregar GLB do Meshy com escala normalizada.

## Carrega o GLB normalizado pra [altura] metros, pés no y=0.
## Retorna um Node3D wrapper (vazio se o arquivo não existir).
## Some sources are Z-up; rotate before measuring only when `z_up` is true.
static func carregar(caminho: String, altura: float, z_up: bool = false) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ModeloGLB"
	if not ResourceLoader.exists(caminho):
		return raiz
	var m: Node3D = (load(caminho) as PackedScene).instantiate()
	raiz.add_child(m)
	var aabb := aabb_rotacionada(m) if z_up else aabb_local_de(m)
	if aabb.size.y > 0.01:
		var f := altura / aabb.size.y
		m.scale = Vector3.ONE * f
		m.position.y = -aabb.position.y * f
	if z_up:
		m.rotation_degrees.x = -90.0
	return raiz

## AABB combinado dos meshes filhos, no espaço de [no].
##
## DEFEITO CORRIGIDO em 2026-08-26: a versão anterior usava `mesh_mi.transform`,
## ou seja **só a transformação local da malha**, ignorando qualquer nó pai com
## escala ou rotação no meio. Funcionava por acidente nos GLB do Meshy (malha
## filha direta da raiz) e quebrou no primeiro GLB do Neural4D com hierarquia:
## a árvore entrou no jogo gigante e preta
## (`tests/provas/floresta/floresta_chao.png`).
static func aabb_local_de(no: Node3D) -> AABB:
	var resultado := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var mesh_mi := mi as MeshInstance3D
		var ate_raiz := _transform_relativa(mesh_mi, no)
		for canto in _cantos(mesh_mi.get_aabb()):
			var p: Vector3 = ate_raiz * canto
			if primeiro:
				resultado.position = p
				primeiro = false
			else:
				resultado = resultado.expand(p)
	return resultado

## Transformação acumulada de [de] até [ate], sem depender de estar na cena.
static func _transform_relativa(de: Node3D, ate: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var atual: Node = de
	while atual != null and atual != ate:
		if atual is Node3D:
			t = (atual as Node3D).transform * t
		atual = atual.get_parent()
	return t

static func aabb_rotacionada(no: Node3D) -> AABB:
	var resultado := AABB()
	var primeiro := true
	var rotacao := Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3.ZERO)
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var mesh_mi := mi as MeshInstance3D
		var ate_raiz := _transform_relativa(mesh_mi, no)
		for canto in _cantos(mesh_mi.get_aabb()):
			var p: Vector3 = rotacao * ate_raiz * canto
			if primeiro:
				resultado.position = p
				primeiro = false
			else:
				resultado = resultado.expand(p)
	return resultado

static func _cantos(ab: AABB) -> Array:
	return [
		ab.position, ab.end,
		Vector3(ab.position.x, ab.position.y, ab.end.z),
		Vector3(ab.position.x, ab.end.y, ab.position.z),
		Vector3(ab.end.x, ab.position.y, ab.position.z),
		Vector3(ab.position.x, ab.end.y, ab.end.z),
		Vector3(ab.end.x, ab.position.y, ab.end.z),
		Vector3(ab.end.x, ab.end.y, ab.position.z),
	]

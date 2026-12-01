extends SceneTree
## Inspeciona a biblioteca de animacoes importada e o rig do heroi.

func _initialize() -> void:
	for caminho in ["res://assets/animacoes/humano_acoes.glb",
			"res://assets/modelos/heroi/heroi_rigged.glb"]:
		print("== ", caminho)
		if not ResourceLoader.exists(caminho):
			print("   AUSENTE")
			continue
		var cena := (load(caminho) as PackedScene).instantiate()
		var esq := cena.find_child("Skeleton3D", true, false) as Skeleton3D
		var ap := cena.find_child("AnimationPlayer", true, false) as AnimationPlayer
		print("   skeleton=", esq != null, " ossos=", esq.get_bone_count() if esq else -1)
		print("   animation_player=", ap != null)
		if ap:
			var libs := ap.get_animation_library_list()
			var nomes := ap.get_animation_list()
			print("   libs=", libs, " clips=", nomes.size())
			print("   lista=", nomes)
			if nomes.size() > 0:
				var a := ap.get_animation(nomes[0])
				print("   exemplo=", nomes[0], " len=", a.length, " tracks=", a.get_track_count())
				for i in mini(4, a.get_track_count()):
					print("      track[", i, "] tipo=", a.track_get_type(i),
						" path=", a.track_get_path(i))
		cena.free()
	quit(0)

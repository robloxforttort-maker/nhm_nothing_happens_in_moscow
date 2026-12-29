extends RefCounted

static func round_part(parent: Node3D, at: Vector3, size: Vector3, color: String, wheel := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if wheel:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 24
		cylinder.rings = 0
		cylinder.height = 1
		part.mesh = cylinder
		part.rotation.z = PI/2
	else:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 24
		sphere.rings = 10
		part.mesh = sphere
	part.position = at
	part.scale = size
	part.material_override = PedestrianRig.surface(Color(color))
	parent.add_child(part)
	return part

static func uniform(actor: StreetActor) -> void:
	var rig := actor.rig
	for badge: Label3D in rig.torso.find_children("*","Label3D",true,false):
		badge.text = "ОМОН"
	var cloth := rig.outfit.cloth.duplicate() as ShaderMaterial
	cloth.set_shader_parameter("urban",true)
	for part: Node in rig.find_children("*","MeshInstance3D",true,false):
		if part.material_override==rig.outfit.cloth: part.material_override = cloth
	for child: Node in rig.head.get_children():
		if child is MeshInstance3D: child.hide()
	round_part(rig.head,Vector3(0,.11,0),Vector3(.261,.332,.282),"18191c")
	round_part(rig.head,Vector3(0,.136,-.128),Vector3(.174,.047,.033),"b68970")
	for side: int in [-1,1]:
		round_part(rig.head,Vector3(.045*side,.138,-.145),Vector3(.021,.008,.009),"292425")
		round_part(rig.head,Vector3(.132*side,.206,0),Vector3(.059,.15,.19),"313731")
	round_part(rig.head,Vector3(0,.259,0),Vector3(.35,.209,.361),"484a38")
	ServiceArt.block(rig.head,Vector3(0,.237,-.152),Vector3(.305,.096,.052),"1b2023").rotation.x = -.44
	ServiceArt.block(rig.head,Vector3(0,.242,-.183),Vector3(.262,.062,.012),"475863").rotation.x = -.44
	for x: float in [-.14,0.,.14]:
		ServiceArt.block(rig.torso,Vector3(x,.18,-.207),Vector3(.112,.142,.065),"222628")

	kit(rig)

# Выносной щит закрывает только свою площадь. За краями работают обычные зоны тела.
static func shield(actor: StreetActor) -> Area3D:
	var guard := Area3D.new()
	guard.collision_layer = 4
	guard.collision_mask = 0
	guard.monitoring = false
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(.57,1.02,.048)
	var shape := CollisionShape3D.new()
	shape.shape = bounds
	guard.add_child(shape)
	actor.rig.torso.add_child(guard)
	actor.ignore.append(guard.get_rid())
	guard.position = Vector3(-.15,-.02,-.73)
	ServiceArt.block(guard,Vector3.ZERO,bounds.size,"303438")
	for x: float in [-.25,.25]:
		ServiceArt.block(guard,Vector3(x,0,-.032),Vector3(.035,.97,.032),"51575c")
	ServiceArt.block(guard,Vector3(0,.36,-.032),Vector3(.38,.115,.032),"10191e")
	ServiceArt.lettering(guard,"ОМОН",Vector3(0,.14,-.04),.0024,PI)
	return guard

static func kit(rig: PedestrianRig) -> void:
	var vest := Node3D.new()
	rig.torso.add_child(vest)
	var mask := Node3D.new()
	rig.head.add_child(mask)
	for side: int in [-1,1]:
		# Подшлемник, рамка забрала и боковой шарнир.
		round_part(mask,Vector3(side*.047,.137,-.144),Vector3(.043,.014,.009),"d6c6a8")
		round_part(mask,Vector3(side*.044,.137,-.15),Vector3(.015,.014,.008),"282321")
		round_part(mask,Vector3(side*.046,.155,-.139),Vector3(.067,.012,.013),"46352c").rotation.z = side*.13
		round_part(mask,Vector3(side*.159,.221,-.036),Vector3(.028,.071,.071),"171a19",true)
		round_part(mask,Vector3(side*.174,.221,-.036),Vector3(.012,.035,.035),"818573",true)
		ServiceArt.block(mask,Vector3(side*.147,.244,-.108),Vector3(.018,.049,.19),"373c32").rotation.x = .21
		ServiceArt.block(mask,Vector3(side*.092,.078,-.086),Vector3(.023,.14,.019),"353731").rotation.z = -side*.44
		# Подсумки и лямки жилета, ремень, застёжки и наплечники.
		ServiceArt.block(vest,Vector3(side*.154,.392,-.154),Vector3(.088,.229,.072),"191e22").rotation.x = -.17
		ServiceArt.block(vest,Vector3(side*.152,.382,-.199),Vector3(.078,.042,.026),"5c6258")
		ServiceArt.block(vest,Vector3(side*.152,.382,-.214),Vector3(.06,.026,.01),"282c2d")
		ServiceArt.block(vest,Vector3(side*.22,.146,.017),Vector3(.067,.17,.267),"242929")
		ServiceArt.block(vest,Vector3(side*.202,.081,-.137),Vector3(.118,.163,.112),"30332d")
		for j: int in 3:
			ServiceArt.block(vest,Vector3(side*.203,.053+j*.033,-.196),Vector3(.11,.012,.01),"494b43")
		var arm := rig.hands[0 if side<0 else 1]
		round_part(arm,Vector3(.071*side,-.104,0),Vector3(.066,.148,.126),"1d2429")
		round_part(arm,Vector3(.097*side,-.107,0),Vector3(.026,.117,.104),"af9256")
		round_part(arm,Vector3(.104*side,-.107,0),Vector3(.023,.097,.084),"303a49")
		for j: int in 3:
			ServiceArt.block(arm,Vector3(.116*side,-.084-j*.014,0),Vector3(.006,.014,.056),["d9d6c8","424c87","9f3634"][j])
		var knee := rig.knees[0 if side<0 else 1]
		round_part(knee,Vector3(0,-.048,-.091),Vector3(.151,.182,.084),"282c30")
		for j: int in 3:
			ServiceArt.block(knee,Vector3(0,-.081+j*.034,-.134),Vector3(.09,.014,.012),"41494d")
		round_part(knee,Vector3(0,-.327,0),Vector3(.195,.268,.221),"202122")
		for j: int in 5:
			ServiceArt.block(knee,Vector3(0,-.39+j*.03,-.107),Vector3(.087,.01,.013),"545249").rotation.z = -.16 if j%2 else .16
	round_part(mask,Vector3(0,.079,-.11),Vector3(.138,.132,.082),"1d2021")
	round_part(mask,Vector3(0,.296,0),Vector3(.332,.15,.333),"515540")
	round_part(mask,Vector3(0,.225,0),Vector3(.361,.052,.369),"30332a")
	ServiceArt.block(mask,Vector3(0,.267,-.196),Vector3(.242,.009,.009),"84949b").rotation.x = -.44
	ServiceArt.block(vest,Vector3(0,.021,0),Vector3(.489,.068,.407),"191d1d")
	ServiceArt.block(vest,Vector3(0,.021,-.21),Vector3(.084,.052,.018),"8e8b73")
	ServiceArt.block(vest,Vector3(-.132,.367,-.232),Vector3(.077,.135,.056),"212424")
	ServiceArt.block(vest,Vector3(-.164,.485,-.231),Vector3(.011,.148,.01),"292a29")
	for j: int in 5:
		ServiceArt.block(vest,Vector3(-.132,.351+j*.012,-.263),Vector3(.052,.005,.008),"535657")
	for x: float in [-.14,0.,.14]:
		ServiceArt.block(vest,Vector3(x,.205,-.246),Vector3(.111,.059,.019),"323737")
		ServiceArt.block(vest,Vector3(x,.161,-.258),Vector3(.028,.088,.009),"454943")
		round_part(vest,Vector3(x,.14,-.267),Vector3(.017,.017,.008),"8e8d7c")
	ServiceArt.block(vest,Vector3(.071,.334,-.212),Vector3(.19,.071,.041),"171b1a")
	ServiceArt.lettering(vest,"ОМОН",Vector3(.071,.338,-.235),.00106,PI)
	var batch := preload("res://scripts/city/service_mesh.gd")
	batch.combine(vest,"vest",36)
	batch.combine(mask,"visor",36)

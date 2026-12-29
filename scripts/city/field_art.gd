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

extends Node3D
const RULES := preload("res://resources/response.tres")
const Art := preload("res://scripts/city/field_art.gd")
var fists: Array[Node3D] = []
var combo := 0
var delay := 0.
var blocking := false

func _ready() -> void:
	for side: int in [-1,1]:
		var fist := Node3D.new()
		add_child(fist)
		fists.append(fist)
		Art.round_part(fist,Vector3.ZERO,Vector3(.107,.121,.148),"403b36")
		for i: int in 4:
			Art.round_part(fist,Vector3((i-1.5)*.023,.02,-.046),Vector3(.028,.074,.058),"534b43")
		Art.round_part(fist,Vector3(.042*-side,-.007,-.017),Vector3(.04,.056,.085),"383536")
		Art.round_part(fist,Vector3(.035*side,-.05,.115),Vector3(.129,.148,.237),"354451")
		fist.position = Vector3(.18*side,-.18,-.32)
	hide()

func update(player: CharacterBody3D, dt: float) -> void:
	delay -= dt
	blocking = visible and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not visible: return
	for i: int in 2:
		var reach := sin(PI*clampf(delay/.36,0,1)) if combo%2==i else 0.
		var goal := Vector3((i*2-1)*(.18-reach*.13),-.18+.13*reach,-.32-reach*.34)
		if blocking: goal = Vector3((i*2-1)*.076,-.066,-.26)
		fists[i].position = fists[i].position.lerp(goal,minf(1,dt*27))
	if blocking or delay>0 or not Input.is_action_just_pressed("fire"): return
	combo = 1 if delay<-.7 else combo%RULES.combo+1
	delay = .36
	var point := global_position
	var query := PhysicsRayQueryParameters3D.create(point,point-global_basis.z*1.78,5,[player.target.get_rid()])
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if not result or not result.collider is Hitbox: return
	var victim := result.collider.health.get_parent() as StreetActor
	if not victim or victim.rig.fallen: return
	var hit := DamageInfo.new(19 if combo==RULES.combo else 12,result.position,-global_basis.z)
	hit.source = player
	hit.kind = "punch"
	victim.health.apply_damage(HealthComponent.Part.TORSO,hit)

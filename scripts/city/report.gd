class_name WitnessReport
extends RefCounted

var caller: StreetActor
var phone: Vector3
var time_left := 0.
var label: Label3D
var details: Dictionary
var running := false

static func walk(actor: StreetActor, goal: Vector3, pace: float, dt: float) -> void:
	var dir := actor.steering.steer(actor,goal,dt)
	if actor.health.health<80 and actor.job==Occupation.Role.MILITIA:
		pace *= .59+.22*sin(actor.rig.phase*2.)
	actor.velocity = dir*pace
	actor.move_and_slide()
	if dir.length()>.1:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*9))
	actor.rig.animate(dt,pace,false)

func begin(person: StreetActor, booth: Vector3, evidence: Dictionary) -> void:
	caller = person
	caller.mode = StreetActor.Mode.FLEE
	phone = booth
	details = evidence
	running = true
	time_left = randf_range(10,20)
	caller.assignment = approach
	label = ServiceArt.lettering(caller,"К телефону",Vector3.UP*2.19,.004)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func approach(dt: float) -> void:
	if caller.position.distance_to(phone)>1.35:
		walk(caller,phone,3.38,dt)
	else:
		caller.velocity = Vector3.ZERO
		caller.rig.animate(dt,0,false)
		caller.rig.hands[0].rotation.x = .69
		caller.rig.elbows[0].rotation.x = 1.92

func update(dt: float) -> bool:
	if not running: return false
	if not is_instance_valid(caller) or caller.rig.fallen:
		stop()
		return false
	if caller.position.distance_to(phone)>1.35: return false
	time_left -= dt
	label.text = "Звонок в 02   •   %d с"%ceili(time_left)
	if time_left>0: return false
	stop()
	return true

func stop() -> void:
	running = false
	if is_instance_valid(caller): caller.assignment = Callable()
	if is_instance_valid(label): label.queue_free()

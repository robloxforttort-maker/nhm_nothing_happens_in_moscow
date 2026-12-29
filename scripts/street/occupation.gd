class_name Occupation
extends RefCounted
enum Role { RESIDENT, SELLER, CASHIER, JANITOR, CLERK, GUARD, MILITIA }

static func dress(rig: PedestrianRig,role: Role) -> void:
	rig.outfit.assemble(rig,rig.serial,role)

static func work(rig: PedestrianRig,role: Role,customer: bool) -> void:
	var swing := sin(rig.phase*1.4)
	if role==Role.JANITOR:
		rig.hands[1].rotation.x = 0.23+swing*0.31
		rig.elbows[1].rotation.x = -0.28
		rig.torso.rotation.y = swing*0.24
	elif role in [Role.SELLER,Role.CASHIER,Role.CLERK]:
		rig.head.rotation.x = -0.04 if customer else -0.31
		rig.hands[1].rotation.x = 0.6+swing*0.18
		rig.elbows[1].rotation.x = 1.4 if customer else 0.76
		rig.hands[0].rotation.x = 0.7 if role==Role.CASHIER else 0.2

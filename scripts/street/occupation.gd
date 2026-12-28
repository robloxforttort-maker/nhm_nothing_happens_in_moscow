class_name Occupation
extends RefCounted
enum Role { RESIDENT, SELLER, CASHIER, JANITOR, CLERK, GUARD }

static func dress(rig: PedestrianRig,role: Role) -> void:
	if role==Role.JANITOR:
		for y: float in [0.12,0.37]:
			rig._piece(rig.torso,"box",Vector3(0,y,-0.21),Vector3(0.46,0.052,0.02),Color("c2a858"))
		var shaft := rig._piece(rig.elbows[1],"box",Vector3(0,-0.39,-0.19),Vector3(0.03,1.36,0.03),Color("92613c"))
		shaft.rotation.x = 0.28
		rig._piece(rig.elbows[1],"box",Vector3(0,-1.03,-0.38),Vector3(0.38,0.14,0.13),Color("735440"))
	elif role in [Role.SELLER,Role.CASHIER,Role.CLERK]:
		var apron := Color("693438") if role==Role.SELLER else Color("355051")
		rig._piece(rig.torso,"box",Vector3(0,0.13,-0.207),Vector3(0.45,0.66,0.04),apron)
		rig._piece(rig.torso,"box",Vector3(-0.12,0.36,-0.232),Vector3(0.13,0.067,0.01),Color("ddd6ba"))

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

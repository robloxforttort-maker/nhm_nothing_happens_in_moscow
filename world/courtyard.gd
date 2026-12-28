class_name Courtyard
extends RefCounted
const RUST := Color("664d41")
const SLATE := Color("424c50")
const SNOW := Color("b8c1bf")
var city: Blocks

func _init(blocks: Blocks) -> void:
	city = blocks

func utility(at: Vector3, commercial: bool) -> void:
	var width := 12.0
	var paint := Color("786859") if commercial else Color("555e5a")
	city.box(at+Vector3.UP*1.49,Vector3(width,2.98,5),paint,true)
	city.box(at+Vector3.UP*3,Vector3(width+0.28,0.17,5.34),SNOW,false,"cap")
	for i: int in 3:
		var door := at+Vector3((i-1)*3.9,1.24,2.54)
		city.box(door,Vector3(3.58,2.48,0.09),SLATE)
		for x: float in [-1.68,0,1.68]:
			city.box(door+Vector3(x,0,0.06),Vector3(0.06,2.45,0.05),RUST)
		if commercial and i!=1:
			city.box(door+Vector3(0,0.28,0.06),Vector3(3.24,1.46,0.04),Color("33434a"))
		else:
			city.box(door+Vector3(0.2,-0.12,0.09),Vector3(0.06,0.28,0.07),SNOW)
	if commercial:
		var signboard := Label3D.new()
		signboard.text = "РЕМОНТ ОБУВИ     •     МАСТЕРСКАЯ"
		signboard.pixel_size = 0.011
		signboard.modulate = Color("d6c7a0")
		signboard.position = at+Vector3(0,2.71,2.65)
		signboard.visibility_range_end = 56
		city.add_child(signboard)

func yard(p: Vector3) -> void:
	for i: int in 3:
		var bin := p+Vector3(1.46*i,0,0)
		city.box(bin+Vector3.UP*0.53,Vector3(1.27,1.06,1),Color("344e45"),true)
		city.box(bin+Vector3.UP*1.09,Vector3(1.31,0.07,1.04),SLATE)
		city.box(bin+Vector3(0,1.14,-0.12),Vector3(1.2,0.05,0.66),SNOW)
	city.obstacle(p+Vector3(1.5,0.68,-0.8),Vector3(5.5,1.36,0.1))
	for i: int in 12:
		city.box(p+Vector3(i*0.47-1.1,0.7,-0.8),Vector3(0.42,1.4,0.06),RUST if i%3 else SLATE)
	city.box(p+Vector3(1.5,1.41,-0.8),Vector3(5.6,0.05,0.17),SNOW)

func playground(center: Vector3,utility: bool) -> void:
	var p := center+Vector3(-13,0,-4)
	if utility:
		city.box(p+Vector3.UP*1.8,Vector3(5,3.6,3.9),Color("76756a"),true)
		city.box(p+Vector3.UP*3.64,Vector3(5.4,.16,4.14),SNOW,false,"cap")
		city.box(p+Vector3(0,1.42,2),Vector3(2,2.84,.16),SLATE)
		for i: int in 6:
			city.box(p+Vector3(0,.42+i*.12,2.09),Vector3(1.81,.064,.061),RUST)
		return
	for x: int in [-2,2]:
		city.box(p+Vector3(x,1.4,0),Vector3(.11,2.8,.11),RUST,true)
	city.box(p+Vector3.UP*2.8,Vector3(4.12,.11,.11),RUST)
	for x: int in [-1,1]:
		city.box(p+Vector3(x,.61,0),Vector3(.91,.12,.51),Color("886035"),true,"timber")
		for i: int in [-1,1]:
			city.box(p+Vector3(x+.41*i,1.68,0),Vector3(.032,2.15,.032),SLATE)
	for i: int in 7:
		city.box(center+Vector3(11,.31+.31*i,6),Vector3(1.6,.07,.07),RUST)
	for x: float in [10.2,11.8]:
		city.box(center+Vector3(x,1.2,6),Vector3(.11,2.4,.11),SLATE,true)

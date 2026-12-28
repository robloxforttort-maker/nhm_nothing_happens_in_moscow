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
	city.box(at+Vector3.UP*3,Vector3(width+0.28,0.17,5.34),SNOW)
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

func bare_tree(p: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	for i: int in 7:
		var origin := p+Vector3.UP*h*(0.32+i*0.075)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4+rng.randf()*0.45)
		var tip := origin+(axis*0.23+Vector3.UP*0.24)*h
		_branch(origin,tip,0.103)
		_branch(tip,tip+(axis*0.09+Vector3.UP*0.23)*h,0.048)
		_branch(tip,tip+(axis.rotated(Vector3.UP,0.86)*0.17+Vector3.UP*0.09)*h,0.039)

func _branch(a: Vector3,b: Vector3,r: float) -> void:
	var size := Vector3(r,a.distance_to(b),r)
	var basis := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	city.box((a+b)/2,size,Color("493f39"),false,"solid",basis)
	if r>0.07:
		city.box((a+b)/2+Vector3.UP*0.08,size*Vector3(0.77,0.94,0.65),SNOW,false,"solid",basis)

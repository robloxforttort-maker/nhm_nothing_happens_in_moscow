class_name District
extends Blocks

const SEED := 77125
const SNOW := Color("cdd6df")
const STEEL := Color("374859")
const ROAD := Color("45494d")
const WALK := Color("959b9c")
const PALETTE := [Color("875947"),Color("aea18d"),Color("92938e"),Color("708085"),Color("796353")]
var footprints: Array[AABB] = []
var decor := Courtyard.new(self)
var paths := Footpaths.new()
var rng := RandomNumberGenerator.new()
var lamps: Array[Vector3] = []
var lights: Array[OmniLight3D] = []
var last_eye := Vector3.INF

func _ready() -> void:
	super()
	rng.seed = SEED
	box(Vector3(0,-0.5,0), Vector3(500,1,500), SNOW, true)
	for sign_value: int in [-1,1]:
		obstacle(Vector3(250.5*sign_value,4,0),Vector3(1,8,500))
		obstacle(Vector3(0,4,250.5*sign_value),Vector3(500,8,1))
	for street: int in range(-200,201,100):
		avenue(street)
	for x: int in range(-250,251,100):
		for z: int in range(-250,251,100):
			block(x,z)
	Market.new(self).build()
	for road: int in [-100,0,100]:
		for z: int in [19,80]:
			var barrier := Vector3(road+4,0,z)
			box(barrier+Vector3.UP*0.8,Vector3(1.5,1.6,2.7),Color("808893"),true)
			box(barrier+Vector3.UP*1.63,Vector3(1.58,0.1,2.78),SNOW)
	for index: int in 8:
		var light := OmniLight3D.new()
		light.omni_range = 14
		light.light_color = Color("ffbb61")
		add_child(light)
		lights.append(light)
	finish()
	paths.build(body)

func avenue(s: int) -> void:
	for axis: int in 2:
		var along := Vector3.FORWARD if axis == 0 else Vector3.RIGHT
		var across := Vector3.RIGHT if axis == 0 else Vector3.BACK
		var base := across * s
		box(base,along.abs()*500+across*18+Vector3.UP*0.02,WALK)
		box(base,along.abs()*500+across*11+Vector3.UP*(0.04+axis*0.006),ROAD)
		for side: int in [-1,1]:
			for k: int in range(-250,250,5):
				if abs(k)%100 < 10 or abs(k)%100 > 90:
					continue
				var p := base + along*k + across*side*5.5
				box(p,along.abs()*5+across*0.46+Vector3.UP*0.17,Color("8a8880"))
				box(p-across*side*0.6,along.abs()*5+across*0.12+Vector3.UP*0.06,WALK)
				if side == 1:
					box(base+along*k,along.abs()*2.6+across*0.14+Vector3.UP*0.06,SNOW)
				if (k-10*side)%30 == 0:
					lamp(p+across*side*0.8)
				if side == 1 and (k%100 == 10 or k%100 == -90):
					for stripe: int in range(-4,5):
						box(base+along*k+across*stripe, along.abs()*3+across*0.52+Vector3.UP*0.064,SNOW)
		if axis == 0:
			for tree_z: int in range(-240,241,20):
				if abs(tree_z)%100 >= 20 and abs(tree_z)%100<=80:
					tree(Vector3(s-10,0,tree_z))
					tree(Vector3(s+10,0,tree_z))
			for z_pos: int in range(-225,226,50):
				car(Vector3(s-3.7,0,z_pos))
				if z_pos % 3 != 0:
					car(Vector3(s-3.7,0,z_pos+6))
			for z: int in [-135,35,165]:
				stop(Vector3(s+8,0,z))

func block(x: int,z: int) -> void:
	var center := Vector3(x,0,z)
	for side: int in [-1,1]:
		if abs(z+side*30) < 250 and abs(x)<250:
			var length := rng.randi_range(16,21)*3.0
			var depth := rng.randf_range(29.5,31.3)
			house(center+Vector3(rng.randf_range(-2,2),0,side*depth),Vector3(length,0,15))
		if abs(x+side*32)<250 and abs(z)<250:
			var lot_center := center+Vector3(side*32,0,0)
			var fixed: bool = abs(lot_center.x)<=118 and z in [-50,50,150]
			if not fixed:
				lot_center.x += rng.randf_range(-1.1,1.1)
				lot_center.z += rng.randf_range(-2,2)
			house(lot_center,Vector3(12,0,30 if fixed else rng.randi_range(7,10)*3))
	if abs(x)==250 or abs(z)==250:
		return
	var utility := center+Vector3(14,0,-14)
	decor.utility(utility,(x+z)%300==0)
	footprints.append(AABB(utility-Vector3(6,0,2.5),Vector3(12,3,5)))
	decor.yard(center+Vector3(-21,0,-7.5))
	box(center,Vector3(52,0.022,10),WALK)
	box(center,Vector3(8,0.025,44),WALK)
	for side: int in [-1,1]:
		box(center+Vector3(0,0,side*18.8),Vector3(90,0.026,5.2),ROAD)
		var lot := center+Vector3(0,0,side*15)
		box(lot,Vector3(49,0.034,11),ROAD)
		for i: int in range(-7,8):
			var p := lot + Vector3(i*3,0,-side*2)
			box(p+Vector3(1.5,0,0),Vector3(0.09,0.055,5),SNOW)
			if side<0 and i>=2:
				continue
			if abs(i)>1 and rng.randf()<0.68:
				car(p)
		for i: int in range(-3,4):
			if i != 0:
				tree(center+Vector3(i*7,0,side*6))
				if abs(i)!=2:
					tree(center+Vector3(i*10,0,side*40))
		bench(center+Vector3(10*side,0,4))
		for offset: int in [-32,32]:
			lamp(center+Vector3(offset,0,15*side))

func house(p: Vector3, size: Vector3) -> void:
	var h := 15.0 if rng.randf()<0.46 else 27.0
	var base := 3.0 if p == Vector3(18,0,50) else 0.0
	size.y = h-base
	footprints.append(AABB(p-Vector3(size.x/2,-base,size.z/2),size))
	box(p+Vector3.UP*(h+base)/2,size,PALETTE[rng.randi_range(0,4)],true,"wall")
	box(p+Vector3.UP*h, Vector3(size.x+0.6,0.6,size.z+0.6),SNOW)
	box(p+Vector3.UP*(h+1),Vector3(6,2,5),STEEL)
	var across := Vector3.RIGHT if size.x>size.z else Vector3.BACK
	var outward := Vector3.BACK if size.x>size.z else Vector3.RIGHT
	for sign_value: int in [-1,1]:
		var face := p+outward*sign_value*(minf(size.x,size.z)/2+0.09)
		var pipe := face+across*(maxf(size.x,size.z)/2-0.45)
		box(pipe+Vector3.UP*(h+base)/2,Vector3(0.16,h-base,0.16),Color("514f49"),false,"metal")
		for i: int in 4:
			box(face-across*3+Vector3.UP*(base+0.34+i*0.095),across*1.2+outward*0.09+Vector3.UP*0.06,STEEL)
		if size.x<size.z and base==0:
			var entry := face-outward*sign_value*0.02+across*6
			box(entry+Vector3.UP*1.24,Vector3(0.18,2.48,1.86),STEEL)
			box(entry+Vector3.UP*2.57,Vector3(1.7,0.13,2.32),SNOW)
			box(entry+Vector3.UP*1.83+outward*sign_value*0.11,Vector3(0.08,0.57,1.54),Color("908973"))
	if size.x < size.z:
		return
	for side: int in [-1,1]:
		for offset: int in [-21,0,21]:
			var door := p+Vector3(offset,0,7.56*side)
			box(door+Vector3(0,1.87,0.1*side),Vector3(1.95,0.56,0.05),Color("62706c"))
			box(door+Vector3(0,1.2,0.12*side),Vector3(0.07,2.4,0.06),Color("1d2625"))
			box(door+Vector3.UP*1.3,Vector3(2.3,2.6,0.16),STEEL)
			box(door+Vector3(0,2.6,side*0.65),Vector3(3.5,0.22,1.7),SNOW,true)
			box(door+Vector3(0,2.4,side*0.2),Vector3(1.2,0.12,0.12),SNOW,false,"glow")
		for offset: int in [-13,13]:
			for floor_index: int in range(1,int(h/3)):
				var balcony := p+Vector3(offset,3*floor_index+0.4,8*side)
				box(balcony,Vector3(5,0.94,1.2),STEEL)
				box(balcony+Vector3(0,0,0.62*side),Vector3(4.84,0.74,0.04),Color("686961") if floor_index%3 else Color("764b37"))
				box(balcony+Vector3.UP*0.5,Vector3(5.1,0.09,1.3),SNOW)

func tree(p: Vector3) -> void:
	var h := rng.randf_range(4,9)
	box(p+Vector3.UP*h*0.4,Vector3(0.42,h*0.8,0.42),Color("574947"),true)
	if rng.randf()<0.57:
		decor.bare_tree(p,h,rng)
		return
	for i: int in 3:
		var width := h*(0.39-0.074*i)
		var at := p+Vector3.UP*h*(0.38+0.19*i)
		box(at,Vector3(width,h*0.52,width),Color("243e37"),false,"pine")
		box(at+Vector3.UP*h*0.07,Vector3(width*0.93,h*0.48,width*0.93),SNOW,false,"pine")

func lamp(p: Vector3) -> void:
	box(p+Vector3.UP*3.1,Vector3(0.16,6.2,0.16),STEEL,true,"metal")
	box(p+Vector3.UP*0.39,Vector3(0.33,0.78,0.33),STEEL)
	var side := -signf(fposmod(p.x+50,100)-50)
	var end := p + Vector3(side*1.06,6.0,0)
	box(p+Vector3(side*0.5,6.13,0),Vector3(1.27,0.1,0.1),STEEL)
	box(end,Vector3(1.03,0.22,0.48),Color("555147"))
	box(end+Vector3.UP*0.14,Vector3(1.02,0.09,0.48),SNOW)
	box(end+Vector3.DOWN*0.17,Vector3(0.86,0.15,0.38),SNOW,false,"glow")
	lamps.append(end+Vector3.DOWN*0.31)

func car(p: Vector3) -> void:
	box(p+Vector3.UP*0.65,Vector3(1.92,0.85,4.45),PALETTE[rng.randi_range(0,4)],true)
	box(p+Vector3.UP*1.29,Vector3(1.7,0.61,2.6),STEEL,true)
	for side: int in [-1,1]:
		box(p+Vector3(0,1.09,side*1.75),Vector3(1.9,0.06,0.95),SNOW)
		box(p+Vector3(0,0.55,side*2.24),Vector3(0.64,0.18,0.04),SNOW)
		for edge: int in [-1,1]:
			box(p+Vector3(edge*0.65,0.8,side*2.24),Vector3(0.44,0.19,0.04),Color("be3925") if side == 1 else SNOW)
	box(p+Vector3.UP*1.61,Vector3(1.76,0.09,2.66),SNOW)
	for x: float in [-0.88,0.88]:
		for z: float in [-1.38,1.38]:
			box(p+Vector3(x,0.32,z),Vector3(0.27,0.63,0.63),Color("202634"))

func bench(p: Vector3) -> void:
	for i: int in 2:
		box(p+Vector3(0,0.75+0.18*i,0.24),Vector3(2.38,0.135,0.1),Color("684939"),false,"timber")
	box(p+Vector3.UP*0.48,Vector3(2.4,0.14,0.56),Color("7d5136"),true,"timber")
	for side: int in [-1,1]:
		box(p+Vector3(side,0.22,0),Vector3(0.09,0.44,0.46),STEEL)

func stop(p: Vector3) -> void:
	lamps.append(p + Vector3.UP * 2.51)
	box(p+Vector3.UP*2.61,Vector3(0.35,0.09,3.1),SNOW,false,"glow")
	box(p+Vector3(1,1.5,0),Vector3(0.16,3,5),STEEL,true)
	for side: int in [-1,1]:
		box(p+Vector3(-1.14,1.5,2.38*side),Vector3(0.11,3,0.11),STEEL,true)
		box(p+Vector3(0,0.25,1.63*side),Vector3(0.36,0.5,0.14),STEEL)
	box(p+Vector3(0.88,1.7,0),Vector3(0.09,1.35,3.7),Color("648292"))
	box(p+Vector3.UP*3,Vector3(2.7,0.22,5.3),SNOW,true)
	box(p+Vector3(0,2.8,0),Vector3(2.65,0.32,5.24),Color("354d60"))
	box(p+Vector3.UP*0.52,Vector3(0.62,0.15,3.8),Color("bb7946"),true)
	var label := Label3D.new()
	label.text = "А    •    СНЕЖНАЯ УЛИЦА     77"
	label.rotation.y = -PI/2
	label.position = p+Vector3(-1.34,2.8,0)
	label.pixel_size = 0.008
	label.outline_size = 0
	label.visibility_range_end = 58
	add_child(label)

func update(eye: Vector3, night: float) -> void:
	glow.emission_energy_multiplier = night*4
	facade.set_shader_parameter("night",night)
	if last_eye.distance_squared_to(eye)>16:
		last_eye = eye
		lamps.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.distance_squared_to(eye)<b.distance_squared_to(eye))
		for i: int in lights.size():
			lights[i].position = lamps[i]
	for light: OmniLight3D in lights:
		light.light_energy = night * 3.4 * (1.0 - smoothstep(17,36,light.position.distance_to(eye)))
		light.visible = light.light_energy > 0.01

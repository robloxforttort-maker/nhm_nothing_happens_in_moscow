class_name Market
extends RefCounted

const CREAM := Color("f3e2b6")
const WOOD := Color("634634")
const IRON := Color("293443")
const TEAL := Color("23413b")
const RED := Color("6a2b27")
const GOLD := Color("c49b62")
const GLASS := Color("2b3639")
const PAPER := Color("fff1cd")
var city: Blocks

func _init(blocks: Blocks) -> void:
	city = blocks

func lettering(pos: Vector3, caption: String, scale: float, ink := CREAM, reverse := false) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font = preload("res://ui/fonts/ptserifcaption/PT_Serif-Caption-Web-Regular.ttf") if scale<0.012 else preload("res://ui/fonts/russoone/RussoOne-Regular.ttf")
	label.position = pos
	label.rotation.y = PI/2 if reverse else -PI/2
	label.pixel_size = scale
	label.font_size = 48
	label.modulate = ink
	label.outline_size = 0
	label.visibility_range_end = 65
	city.add_child(label)

func build() -> void:
	# Replace the first storey of a single residential block. Both doors face west.
	for z: float in [35.15,50.0,64.85]:
		city.box(Vector3(18,1.5,z),Vector3(12,3,0.3),Color("b8ae90"),true)

	for index: int in [Shops.Store.SECOND_HAND, Shops.Store.ARMORY]:
		storefront(Shops.CENTERS[index],index == Shops.Store.ARMORY)
	for x: int in [-100,0,100]:
		for z: int in [-50,50,150]:
			var center := Vector3(x-10,0,z)
			kiosk(center, "ВИДЕОПРОКАТ" if z==50 else "ПРЕССА")
			for side: int in [-1,1]:
				tent(center + Vector3(0,0,side*5),side)
			notice(Vector3(x+11.95,1.6,z+0.8))
			var ad := Vector3(x-11.82,4.55,z)
			city.box(ad,Vector3(0.26,2.27,10.8),IRON)
			city.box(ad+Vector3.RIGHT*0.15,Vector3(0.07,2.09,10.62),RED if z == 50 else TEAL)
			city.box(ad+Vector3.UP*1.17,Vector3(0.48,0.12,10.88),Color.WHITE)
			var headline := "ВИДЕОСАЛОН   «ОРБИТА»" if z == 50 else "ФОТО   •   ЭКСПРЕСС"
			var subtitle := "КАССЕТЫ    ★    ПРОКАТ    ★    VHS" if z == 50 else "ПРОЯВКА   И   ПЕЧАТЬ   ЗА   ЧАС"
			lettering(ad+Vector3(0.21,0.34,0),headline,0.014,PAPER,true)
			lettering(ad+Vector3(0.21,-0.49,0),subtitle,0.008,GOLD,true)

func storefront(z: float, armory: bool) -> void:
	var base := Vector3(12,0,z)
	interior(z,armory)
	var paint := TEAL if armory else RED
	var title := "Б Е Р К У Т    •    ОРУЖИЕ" if armory else "К О М И С С И О Н Н Ы Й"
	city.box(base+Vector3(5.8,0,0),Vector3(11.6,0.046,14.68),Color("786e5a"))
	city.box(base+Vector3(6,2.97,0),Vector3(12,0.06,14.8),CREAM)
	for side: int in [-1,1]:
		city.box(base+Vector3(0.17,1.5,4.23*side),Vector3(0.34,3,6.3),paint,true)
		city.box(base+Vector3(-0.02,1.4,4.25*side),Vector3(0.08,1.75,5.28),IRON)
		for i: int in range(-2,3):
			var pane := base+Vector3(-0.08,1.4,4.25*side+i)
			city.box(pane,Vector3(0.06,1.55,0.95),GLASS)
			city.box(pane+Vector3(-0.04,0.45,0),Vector3(0.04,0.055,0.99),IRON)
		city.box(base+Vector3(-0.19,0.55,4.25*side),Vector3(0.44,0.09,5.4),Color.WHITE)
		city.box(base+Vector3(0,1.23,1.12*side),Vector3(0.41,2.46,0.12),GOLD)
		city.box(base+Vector3(4,2.88,side*2.5),Vector3(2.4,0.08,0.33),Color.WHITE,false,"glow")
		# Wooden display cases with alternating stacks of goods.
		var rack := base + Vector3(5,0,side*5.7)
		city.box(rack+Vector3.UP*1.2,Vector3(5,2.4,0.62),WOOD,true)
		for shelf: int in range(4):
			var ledge := rack+Vector3(0,0.3+0.55*shelf,-0.45*side)
			city.box(ledge,Vector3(5,0.07,0.4),CREAM)
			for j: int in range(-5,6):
				var h := 0.21 + 0.07*((j+5+shelf)%4)
				city.box(ledge+Vector3(j*0.42,h/2,0),Vector3(0.35,h,0.29),[IRON,TEAL,GOLD,RED][(j+5+shelf)%4])
	city.box(base+Vector3(-0.15,2.83,0),Vector3(0.6,0.88,14.88),paint,true)
	city.box(base+Vector3(-0.27,3.33,0),Vector3(1.1,0.14,14.9),Color.WHITE)
	for y: float in [2.45,3.22]:
		city.box(base+Vector3(-0.47,y,0),Vector3(0.04,0.04,14.8),GOLD)
	for bar: int in range(-7,8):
		city.box(base+Vector3(-.47,2.84,bar),Vector3(.023,.72,.023),paint.lightened(.075))
	lettering(base+Vector3(-0.53,2.84,0),title,.014)
	for k: int in [-1,1]:
		var at := base+Vector3(-.17,1.28,2.19*k)
		city.box(at,Vector3(.05,.9,1.04),Color("c9b990"))
		lettering(at+Vector3(-.04,.17,0),"РЕЖИМ" if k<0 else "ОБМЕН",.0046,IRON)
		lettering(at+Vector3(-.04,-.12,0),"с 9 до 19" if k<0 else "ПРИЁМ",.0042,RED)
		for j: int in range(9):
			city.box(base+Vector3(-.125,1.35,(2.86+.42*j)*k),Vector3(.034,1.59,.024),IRON,false,"metal")
		for y: float in [.75,1.92]:
			city.box(base+Vector3(-.133,y,k*4.56),Vector3(.037,.028,3.46),IRON)
		for j: int in range(6):
			city.box(base+Vector3(6+j,1.25,7.3*k),Vector3(.96,2.48,.05),Color("86765a"),false,"timber")
	lettering(base+Vector3(-0.18,1.28,4.25),"9 — 19     БЕЗ ВЫХОДНЫХ",0.006)
	lettering(base+Vector3(-0.18,1.26,-4.25),"ОРУЖИЕ" if armory else "ПРИЁМ   •   ПРОДАЖА",0.008,GOLD)
	for k: int in range(6):
		city.box(base+Vector3(6.41,0.48,k-2.5),Vector3(.1,.71,.93),WOOD,false,"timber")
	var counter := base+Vector3(7,0,0)
	city.box(counter+Vector3.UP*0.48,Vector3(1,0.96,6),WOOD,true)
	city.box(counter+Vector3.UP*1.0,Vector3(1.12,0.09,6.12),CREAM)
	city.box(counter+Vector3(-0.52,0.61,0),Vector3(0.06,0.55,5.6),paint)
	city.box(counter+Vector3(0,1.2,1.65),Vector3(0.47,0.31,0.53),IRON)
	city.box(counter+Vector3(-0.25,1.26,1.65),Vector3(0.06,0.13,0.42),Color("a1cb88"))
	lettering(counter+Vector3(-0.57,0.61,0),"БЕРКУТ" if armory else "НАХОДКА",0.007)
	var sign_pos := base+Vector3(11.52,1.95,-.55)
	city.box(sign_pos,Vector3(0.15,1.45,4.6),paint)
	lettering(sign_pos+Vector3(-0.1,0.26,0),"БЕРКУТ" if armory else "НАХОДКА",0.012)
	lettering(sign_pos+Vector3(-0.1,-0.28,0),"★    МОСКВА    •    1995    ★",0.005,GOLD)
	for side: int in [-1,1]:
		var cabinet := base+Vector3(11,0,side*5.22)
		city.box(cabinet+Vector3.UP*1.18,Vector3(0.82,2.36,3.45),IRON,true)
		for row: int in 3:
			var shelf := cabinet + Vector3(-0.58,0.65*row+0.5,0)
			city.box(shelf,Vector3(0.43,0.08,3.5),CREAM)
			for j: int in 7:
				city.box(shelf+Vector3(0,0.24,j*0.46-1.36),Vector3(0.31,0.44,0.4),[TEAL,WOOD,RED,GOLD][(row+j)%4])
	var light := OmniLight3D.new()
	light.position = base+Vector3(5,2.4,0)
	light.light_color = Color("ffdfab")
	light.light_energy = 1.85
	light.omni_range = 8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28
	city.add_child(light)

func kiosk(p: Vector3, title: String) -> void:
	city.box(p+Vector3.UP*1.29,Vector3(2.5,2.58,3.8),TEAL,true)
	city.box(p+Vector3.UP*2.63,Vector3(3.06,0.18,4.12),Color.WHITE)
	city.box(p+Vector3(1.27,2.23,0),Vector3(0.13,0.53,3.8),RED)
	lettering(p+Vector3(1.35,2.23,0),title,0.009,PAPER,true)
	city.box(p+Vector3(1.26,1.46,0),Vector3(0.08,0.94,3.43),IRON)
	city.box(p+Vector3(1.4,0.99,0),Vector3(0.52,0.11,3.55),CREAM)
	for i: int in 10:
		city.box(p+Vector3(1.33,1.28,i*0.33-1.5),Vector3(0.04,0.43,0.28),[RED,PAPER,GLASS,GOLD][i%4])

func tent(p: Vector3, side: int) -> void:
	var cloth := RED if side == 1 else TEAL
	for i: int in 9:
		var stripe := cloth if i%2 else PAPER
		city.box(p+Vector3(0,2.3,i*0.42-1.68),Vector3(3,0.21,0.42),stripe)
		city.box(p+Vector3(1.45,2.11,i*0.42-1.68),Vector3(0.1,0.32,0.42),stripe)
	city.box(p+Vector3.UP*2.45,Vector3(2.9,0.12,3.7),Color.WHITE)
	city.box(p+Vector3(-1.2,1.1,0),Vector3(0.09,2.2,3.6),cloth,true)
	for edge: int in [-1,1]:
		city.box(p+Vector3(1,1.15,1.77*edge),Vector3(0.08,2.3,0.08),IRON,true)
	city.box(p+Vector3(0.83,0.46,0),Vector3(0.79,0.92,3.48),WOOD,true)
	for i: int in 5:
		city.box(p+Vector3(0.83,1.05,i*0.65-1.3),Vector3(0.69,0.25,0.56),[RED,GOLD][i%2])

func notice(p: Vector3) -> void:
	city.box(p,Vector3(0.12,1.36,1.46),WOOD)
	for i: int in 4:
		var sheet := p+Vector3(-0.07,0.3-0.61*(i/2),0.32-0.65*(i%2))
		city.box(sheet,Vector3(0.025,0.54,0.58),PAPER if i%2 else GOLD)
		lettering(sheet+Vector3(-0.02,0.06,0),["РЕМОНТ","СДАМ","ОБМЕН","КУПЛЮ"][i],0.0024,IRON)
		for j: int in 5:
			city.box(sheet+Vector3(-0.017,-0.21,0.1*j-0.2),Vector3(0.01,0.09,0.01),WOOD)

func interior(z: float, armory: bool) -> void:
	# Rear service door, with an unobstructed passage between the racks.
	city.box(Vector3(23.8,1.5,z-2.825),Vector3(.4,3,9.35),WOOD,true)
	city.box(Vector3(23.8,1.5,z+5.425),Vector3(.4,3,4.15),WOOD,true)
	city.box(Vector3(23.8,2.68,z+2.6),Vector3(.4,.64,1.5),WOOD,true)
	lettering(Vector3(23.57,2.63,z+2.6),"ВЫХОД",.0045)
	var titles := ["ОХОТА","СНАРЯЖЕНИЕ","ПОДАРКИ"] if armory else ["МОЛОКО","САХАР","ПОДАРКИ"]
	for i: int in 3:
		var p := Vector3(17.82,2.39,z+3.23*(i-1))
		for side: int in [-1,1]:
			city.box(p+Vector3(0,.37,side*.78),Vector3(.023,.56,.023),IRON)
		city.box(p,Vector3(.1,.43,2.47),GOLD)
		city.box(p-Vector3.RIGHT*.06,Vector3(.035,.39,2.41),TEAL if i%2 else RED)
		lettering(p-Vector3.RIGHT*.084,titles[i],.0068)
		for x: float in [14.,16.5,20.6]:
			city.box(Vector3(x,2.89,p.z),Vector3(.41,.08,2.67),IRON)
			for dx: float in [-.1,.1]:
				city.box(Vector3(x+dx,2.835,p.z),Vector3(.068,.062,2.56),PAPER,false,"glow")
	var glass := ServiceArt.block(city,Vector3(18.36,1.08,z),Vector3(.036,.55,6.08),"ffffff")
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.58,.84,.85,.25)
	mat.roughness = .12
	glass.material_override = mat
	for y: float in [.8,1.36]:
		city.box(Vector3(18.36,y,z),Vector3(.11,.065,6.17),GOLD)
	for k: int in range(-3,4):
		city.box(Vector3(18.36,1.08,z+k),Vector3(.055,.55,.043),CREAM)
	for i: int in 27:
		var pos := Vector3(18.7,1.05,z-2.86+i*.217)
		var height := .13+.031*(i%4)
		city.box(pos+Vector3.UP*height*.5,Vector3(.13,height,.139),[RED,TEAL,CREAM,GOLD,IRON][i%5])
		city.box(pos+Vector3(-.068,height*.64,0),Vector3(.01,.044,.117),PAPER)
		city.box(pos+Vector3(-.21,.028,0),Vector3(.023,.049,.107),CREAM)
		if i%3==0:
			city.box(pos+Vector3(0,height+.028,0),Vector3(.065,.063,.066),GOLD)

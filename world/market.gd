class_name Market
extends RefCounted

const CREAM := Color("f3e2b6")
const WOOD := Color("995538")
const IRON := Color("293443")
const TEAL := Color("206761")
const RED := Color("a32e21")
const GOLD := Color("e9ac4a")
const GLASS := Color("486478")
const PAPER := Color("fff1cd")
var city: Blocks

func _init(blocks: Blocks) -> void:
	city = blocks

func lettering(pos: Vector3, caption: String, scale: float, ink := CREAM, reverse := false) -> void:
	var label := Label3D.new()
	label.text = caption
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
	city.box(Vector3(23.8,1.5,50),Vector3(0.4,3,30),WOOD,true)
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
	var paint := TEAL if armory else RED
	var title := "БЕРКУТ   ★   ОРУЖИЕ" if armory else "КОМИССИОННЫЙ"
	city.box(base+Vector3(5.8,0,0),Vector3(11.6,0.046,14.68),Color("c7af88"))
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
	lettering(base+Vector3(-0.49,2.84,0),title,0.012)
	lettering(base+Vector3(-0.13,1.28,4.25),"9 — 19     БЕЗ ВЫХОДНЫХ",0.006)
	lettering(base+Vector3(-0.13,1.26,-4.25),"ОРУЖИЕ" if armory else "ПРИЁМ   •   ПРОДАЖА",0.008,GOLD)
	var counter := base+Vector3(7,0,0)
	city.box(counter+Vector3.UP*0.48,Vector3(1,0.96,6),WOOD,true)
	city.box(counter+Vector3.UP*1.0,Vector3(1.12,0.09,6.12),CREAM)
	city.box(counter+Vector3(-0.52,0.61,0),Vector3(0.06,0.55,5.6),paint)
	city.box(counter+Vector3(0,1.2,1.65),Vector3(0.47,0.31,0.53),IRON)
	city.box(counter+Vector3(-0.25,1.26,1.65),Vector3(0.06,0.13,0.42),Color("a1cb88"))
	lettering(counter+Vector3(-0.57,0.61,0),"БЕРКУТ" if armory else "НАХОДКА",0.007)
	var sign_pos := base+Vector3(11.52,1.95,0)
	city.box(sign_pos,Vector3(0.15,1.45,4.6),paint)
	lettering(sign_pos+Vector3(-0.1,0.26,0),"БЕРКУТ" if armory else "НАХОДКА",0.012)
	lettering(sign_pos+Vector3(-0.1,-0.28,0),"★    МОСКВА    •    1995    ★",0.005,GOLD)
	for side: int in [-1,1]:
		var cabinet := base+Vector3(11,0,side*4.3)
		city.box(cabinet+Vector3.UP*1.18,Vector3(0.82,2.36,3.45),IRON,true)
		for row: int in 3:
			var shelf := cabinet + Vector3(-0.58,0.65*row+0.5,0)
			city.box(shelf,Vector3(0.43,0.08,3.5),CREAM)
			for j: int in 7:
				city.box(shelf+Vector3(0,0.24,j*0.46-1.36),Vector3(0.31,0.44,0.4),[TEAL,WOOD,RED,GOLD][(row+j)%4])
	merchant(counter+Vector3(1,0,0),paint)
	var light := OmniLight3D.new()
	light.position = base+Vector3(5,2.4,0)
	light.light_color = Color("ffdfab")
	light.light_energy = 2.6
	light.omni_range = 8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28
	city.add_child(light)

func merchant(p: Vector3, apron: Color) -> void:
	var skin := Color("dfaa83")
	city.obstacle(p+Vector3.UP*0.9,Vector3(0.46,1.8,0.62))
	city.box(p+Vector3.UP*1.15,Vector3(0.38,0.75,0.53),apron)
	city.box(p+Vector3.UP*1.68,Vector3(0.3,0.32,0.29),skin)
	city.box(p+Vector3.UP*1.85,Vector3(0.33,0.11,0.33),Color("523d32"))
	city.box(p+Vector3(-0.16,1.65,0),Vector3(0.05,0.06,0.05),skin.darkened(0.1))
	city.box(p+Vector3(-0.155,1.59,0),Vector3(0.02,0.014,0.1),WOOD)
	city.box(p+Vector3(-0.2,1.35,0.11),Vector3(0.02,0.08,0.13),CREAM)
	for side: int in [-1,1]:
		city.box(p+Vector3(-0.155,1.7,side*0.067),Vector3(0.016,0.026,0.034),IRON)
		city.box(p+Vector3(0,0.42,side*0.14),Vector3(0.24,0.84,0.2),IRON)
		city.box(p+Vector3(-0.05,1.31,side*0.34),Vector3(0.24,0.43,0.16),CREAM)
		city.box(p+Vector3(-0.27,1.14,side*0.34),Vector3(0.45,0.15,0.16),CREAM)
		city.box(p+Vector3(-0.54,1.14,side*0.34),Vector3(0.16,0.13,0.14),skin)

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

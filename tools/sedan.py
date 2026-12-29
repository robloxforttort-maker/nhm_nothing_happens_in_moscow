"""Blender 4.3: blender -b -P tools/sedan.py -- /tmp/sedan/sedan.glb
Metres in game coordinates: X right, Y up, -Z forward. No imported assets.
"""
import bpy
import math
import sys
from math import pi, sin, cos
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
groups = {}


def material(name, color, metal=0, rough=.5, alpha=1):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1)
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    if alpha < 1:
        bs.inputs["Alpha"].default_value = alpha
        m.surface_render_method = 'BLENDED'
    return m


paint = material('Enamel', (.31,.028,.038), .32,.23)
trim = material('Chrome', (.66,.69,.71), .71,.21)
iron = material('Alloy', (.31,.32,.29), .47,.36)
black = material('Rubber', (.018,.019,.022),0,.78)
dark = material('Recess', (.006,.007,.009))
glass = material('Glass', (.14,.23,.25),.1,.16,.23)
mirror = material('MirrorFace',(.27,.34,.38),.62,.12)
optic = material('Optic',(.48,.49,.46),.31,.16)
lens = material('Lens', (.82,.75,.53),.22,.13)
red = material('Ruby', (.64,.013,.009),.17,.23)
orange = material('Amber', (.94,.21,.008),.12,.24)
snow = material('Frost', (.73,.79,.84),0,.93)
cloth = material('Velour', (.13,.082,.061),0,.92)
wood = material('Veneer', (.23,.074,.022),.06,.32)
mud = material('Salt', (.18,.15,.12),0,.92)
dial = material('Ivory', (.83,.78,.61))


def xyz(p):
    return Vector((p[0],-p[2],p[1]))


def put(name, obj, mat, bevel=0):
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Rounded edge", "BEVEL")
        mod.width, mod.segments = bevel, 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    groups.setdefault(name, []).append(obj)


def box(name, p, size, mat, b=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz(p))
    obj = bpy.context.object
    obj.dimensions = (size[0],size[2],size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    put(name,obj,mat,b)


def rod(name, a, b, r, mat, count=8):
    a,b = xyz(a),xyz(b)
    bpy.ops.mesh.primitive_cylinder_add(vertices=count,radius=r,depth=(b-a).length,location=(a+b)/2)
    obj = bpy.context.object
    obj.rotation_euler = (b-a).to_track_quat('Z','Y').to_euler()
    put(name,obj,mat)


def path(name, points, r, mat):
    for a,b in zip(points,points[1:]):
        rod(name,a,b,r,mat,6)


def skin(name, points, mat, thick=.008):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([xyz(p) for p in points],[],[list(range(len(points)))])
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new("Panel","SOLIDIFY")
    mod.thickness, mod.offset = thick, 0
    bpy.ops.object.modifier_apply(modifier=mod.name)
    put(name,obj,mat)


def hoop(name,p,r,t,mat,side=False):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,major_segments=24,
        minor_segments=6,location=xyz(p),rotation=(0,pi/2,0) if side else (pi/2,0,0))
    put(name,bpy.context.object,mat)


# Lower body, arched wings and three-box silhouette.
box('Shell',(0,.548,0),(1.45,.29,3.94),paint,.045)
box('Shell',(0,.315,0),(1.13,.22,3.82),black,.045)
box('Shell',(0,.764,-1.377),(1.564,.153,1.216),paint,.046)
box('Shell',(0,.764,1.521),(1.564,.153,.928),paint,.046)
box('Seats',(0,.711,.139),(1.424,.054,1.912),black,.019)
box('Seats',(0,.839,1.03),(1.396,.056,.256),black)
box('Dash',(0,.713,-.63),(1.431,.367,.189),black,.029)
box('Hood',(0,.849,-1.372),(1.41,.066,1.213),paint,.028)
box('Boot',(0,.857,1.545),(1.48,.079,.895),paint,.031)
box('Dash',(0,.684,-.615),(1.419,.195,.245),black,.027)
box('Dash',(.423,.747,-.477),(.4,.119,.031),cloth,.011)
box('Dash',(.424,.781,-.449),(.081,.016,.027),trim)
box('Dash',(.04,.624,-.463),(.253,.344,.12),black,.027)
box('Dash',(.04,.707,-.395),(.239,.088,.019),iron,.006)
box('Dash',(.04,.707,-.383),(.142,.061,.017),dark)
for i in range(8):
    box('Dash',(-.021+.017*i,.716,-.373),(.004,.016,.005),dial)
for x in [-.05,.13]:
    rod('Dash',(x,.703,-.39),(x,.703,-.36),.018,black)
box('Dash',(0,.907,-.765),(1.364,.025,.15),black,.01)
box('Roof',(0,1.342,.15),(1.222,.032,1.198),cloth,.012)
box('Roof',(0,1.326,-.438),(1.271,.054,.072),black,.013)
box('Roof',(0,1.395,.16),(1.31,.09,1.274),paint,.043)
box('Snow',(0,1.443,.164),(1.24,.04,1.17),snow,.019)
for i in range(9):
    box('Hood',(-.41+i*.102,.886,-.874),(.063,.006,.088),black)
for s in (-1,1):
    box('Roof',(s*.349,1.322,-.327),(.446,.033,.166),black,.016)
    box('Shell',(s*.771,.473,.003),(.051,.385,1.614),black,.011)
    box('Shell',(s*.74,.644,-.38),(.083,.064,.46),black,.016)
    box('Shell',(s*.804,.621,0),(.006,.008,1.62),iron)
    box('Shell',(s*.805,.461,0),(.006,.015,1.61),iron)
    box('Roof',(s*.761,.847,.132),(.033,.016,1.99),black)
    box('Roof',(s*.762,.872,.132),(.016,.012,1.983),trim)
    suffix = 'L' if s<0 else 'R'
    for end in (-1,1):
        z = 1.21*end
        name = ('FrontWing' if end<0 else 'RearWing')+suffix
        profile = [(.813,.82),(1.987,.804),(1.987,.269),(1.559,.237)]
        profile += [(1.21+.35*cos(i*pi/12),.292+.358*sin(i*pi/12)) for i in range(13)]
        profile += [(.857,.22),(.813,.22)]
        skin(name,[(s*.772,y,end*u) for u,y in profile],paint,.056)
        path(name,[(s*.801,y,end*u) for u,y in profile[4:17]],.011,black)
        rod(name,(s*.566,.29,z),(s*.603,.29,z),.342,dark,24)
        box(name,(s*.744,.84,z+end*.19),(.103,.064,1.16),paint,.016)
        box(name,(s*.777,.301,end*1.762),(.051,.091,.412),mud,.011)
    for start,stop,label in [(-.807,.036,'FrontDoor'),(.046,.807,'RearDoor')]:
        panel = label+suffix
        mid = (start+stop)/2
        box(panel,(s*.765,.542,mid),(.078,.598,stop-start),paint,.015)
        box(panel,(s*.796,.279,mid),(.018,.074,stop-start-.013),mud)
        box(panel,(s*.804,.733,stop-.123),(.016,.058,.173),black,.007)
        box(panel,(s*.821,.744,stop-.123),(.029,.022,.155),trim,.006)
        box(panel,(s*.73,.758,mid),(.034,.15,stop-start),cloth)
    box('Shell',(s*.742,.219,0),(.1,.054,1.71),black,.013)
    box('Shell',(s*.796,.828,.11),(.016,.025,2.04),trim)
    box('Shell',(s*.8,.712,-1.67),(.018,.051,.112),orange)
    # The road salt layer follows the panel shader in Godot.
    for end in [-1,1]:
        z=end*1.21
        liner = [(s*.734,.219,z-.346)]
        liner += [(s*.734,.292+.347*sin(i*pi/16),z-.347*cos(i*pi/16)) for i in range(17)]
        liner.append((s*.734,.219,z+.346))
        skin('ArchLiner',liner,dark)
    a,b,c,d = (s*.76,.86,-.867),(s*.632,1.37,-.455),(s*.632,1.37,.742),(s*.76,.86,1.155)
    skin('SideGlass'+suffix,[a,b,c,d],glass)
    path('Roof',[a,b,c,d],.036,paint)
    path('Roof',[(s*.795,.874,-.845),(s*.669,1.337,-.431),(s*.669,1.337,.71),(s*.785,.87,.842)],.013,black)
    path('Roof',[(s*.645,1.361,.71),(s*.773,.859,.84)],.021,black)
    path('Roof',[(s*.733,.866,-.876),(s*.611,1.356,-.466)],.017,black)
    path('Roof',[(s*.628,1.351,.747),(s*.744,.861,1.154)],.018,black)
    path('Roof',[(s*.738,.857,-.874),(0,.857,-.874)],.014,black)
    path('Roof',[(s*.616,1.358,-.468),(0,1.358,-.468)],.017,black)
    box('Hood',(s*.548,.884,-1.371),(.017,.014,1.129),paint,.005)
    box('Shell',(s*.805,.646,-.385),(.005,.009,.825),paint)
    box('Shell',(s*.805,.646,.429),(.005,.009,.761),paint)
    path('Roof',[(s*.749,.858,.06),(s*.636,1.36,.06)],.037,black)
    path('Roof',[(s*.765,.862,-.584),(s*.667,1.202,-.584)],.013,black)
    skin('Roof',[(s*.765,.851,.86),c,d],paint,.038)
    path('Roof',[(s*.666,1.38,-.471),(s*.666,1.38,.79)],.012,trim)
    box('Mirrors',(s*.774,.871,-.697),(.049,.034,.134),black,.01)
    rod('Mirrors',(s*.758,.866,-.697),(s*.884,.953,-.697),.017,trim)
    rod('Mirrors',(s*.879,.95,-.698),(s*.879,.923,-.698),.027,iron)
    box('Mirrors',(s*.897,.966,-.712),(.182,.106,.045),trim,.021)
    box('Mirrors',(s*.897,.966,-.676),(.188,.117,.025),trim,.011)
    box('Mirrors',(s*.897,.966,-.696),(.184,.114,.061),black,.025)
    box('Mirrors',(s*.897,.966,-.662),(.169,.096,.009),mirror)
    path('Wipers',[(s*.292,.887,-.856),(s*.292-.16,.921,-.829)],.009,black)
    rod('Wipers',(s*.292-.304,.95,-.812),(s*.292+.108,.90,-.851),.009,black)

skin('Windshield',[(-.756,.855,-.873),(.756,.855,-.873),(.633,1.366,-.459),(-.633,1.366,-.459)],glass)
skin('RearGlass',[(-.756,.858,1.158),(.756,.858,1.158),(.633,1.366,.743),(-.633,1.366,.743)],glass)
for s in [-1,1]:
    name = 'FrontBumper' if s<0 else 'RearBumper'
    box(name,(0,.364,s*2.017),(1.6,.132,.136),trim,.025)
    box(name,(0,.36,s*2.082),(1.55,.045,.009),black)
    for x in [-.53,.53]:
        box(name,(x,.373,s*2.058),(.08,.188,.097),black,.015)
        box(name,(x*1.444,.37,s*1.95),(.066,.123,.196),black,.018)
    if s>0:
        box('Tail',(0,.666,1.995),(1.54,.275,.049),black,.015)
        box('Tail',(0,.666,2.018),(1.494,.239,.008),paint)
        box('Tail',(-.38,.236,2.016),(.155,.067,.033),red,.011)
        for x in [-.304,.304]:
            box('Tail',(x,.666,2.044),(.069,.148,.065),black,.012)
        rod('Boot',(0,.826,1.988),(0,.826,2.012),.018,trim)
    else:
        for x in [-.166,.166]:
            box('Grille',(x,.463,-1.994),(.304,.043,.019),dark)
    if s>0:
        box('Shell',(s*.787,.71,.934),(.028,.121,.172),black,.004)
        box('Shell',(s*.795,.71,.934),(.019,.11,.161),paint,.004)
    for i in range(4):
        box('Roof',(s*(.736-i*.006),.929+i*.018,.966),(.017,.012,.156),black)
    box('Shell',(s*.691,.203,1.547),(.183,.234,.016),black)
    for z in [-.81,.041,.812]:
        box('Shell',(s*.804,.557,z),(.005,.511,.008),dark)
    box('Roof',(s*.747,.875,.047),(.022,.014,1.805),trim)
    box('Shell',(s*.761,.828,1.628),(.078,.075,.701),paint,.019)

box('Grille',(0,.682,-1.988),(1.538,.25,.052),trim,.018)
box('Grille',(0,.682,-2.017),(1.504,.222,.014),dark)
for i in range(8):
    box('Grille',(0,.583+i*.028,-2.036),(.777,.009,.022),trim)
for j in range(-9,10):
    box('Grille',(j*.041,.68,-2.032),(.005,.214,.014),iron)
for s in [-1,1]:
    for x in [.48,.668]:
        rod('Lights',(s*x,.694,-2.019),(s*x,.694,-2.04),.092,black,32)
        rod('Lights',(s*x,.694,-2.04),(s*x,.694,-2.047),.088,trim,32)
        hoop('Lights',(s*x,.694,-2.049),.082,.006,trim)
        rod('Lights',(s*x,.694,-2.048),(s*x,.694,-2.051),.077,black,32)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=10,location=xyz((s*x,.694,-2.05)))
        bulb=bpy.context.object
        bulb.scale=(.074,.014,.074)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        bpy.ops.object.shade_smooth()
        put('Lights',bulb,optic)
    box('Lights',(s*x+i*.032,.694,-2.058),(.005,.107,.003),iron)
    box('Lights',(s*.583,.507,-2.033),(.059,.057,.028),lens)
    box('Lights',(s*.672,.507,-2.033),(.113,.057,.028),orange,.008)
    box('Tail',(s*.515,.671,1.99),(.402,.171,.085),trim,.013)
    for j,m in enumerate([red,red,red,orange]):
        box('Tail',(s*(.362+j*.1),.67,2.038),(.097,.145,.026),m,.009)
    box('Tail',(s*.512,.686,2.053),(.176,.045,.006),lens)
    box('Tail',(s*.514,.653,2.054),(.405,.009,.007),dark)
rod('Shell',(.38,.214,1.85),(.38,.214,2.073),.031,iron)

pivots = {}
for s in [-1,1]:
    for end in [-1,1]:
        name = ('Front' if end<0 else 'Rear')+('Left' if s<0 else 'Right')
        x,y,z = s*(.685 if end<0 else .66),.288,end*1.21
        pivots[name]=(x,y,z)
        def disk(a,b,r,m,n=20):
            rod(name,(x+s*a,y,z),(x+s*b,y,z),r,m,n)
        disk(-.0875,.0875,.2876,black,28)
        disk(.087,.091,.185,iron)
        disk(.091,.094,.157,dark)
        disk(.094,.104,.13,trim)
        disk(.104,.118,.096,iron)
        disk(.118,.126,.052,trim)
        hoop(name,(x+s*.09,y,z),.226,.005,dark,True)
        hoop(name,(x+s*.09,y,z),.175,.008,trim,True)
        for j in range(4):
            t=pi/2*j+.6
            rod(name,(x+s*.118,y+.072*cos(t),z+.072*sin(t)),(x+s*.124,y+.072*cos(t),z+.072*sin(t)),.009,dark,6)
        for i in range(8):
            t=i*pi/4
            rod(name,(x+s*.104,y+.113*cos(t),z+.113*sin(t)),(x+s*.106,y+.113*cos(t),z+.113*sin(t)),.012,black,6)
        rod('FarWheels',(x-.09,y,z),(x+.09,y,z),.288,black,12)
    for z in [.03,.717]:
        box('Seats',(s*.357,.579,z),(.567,.18,.577),cloth,.052)
        box('Seats',(s*.357,.835,z+.231),(.56,.56,.135),cloth,.057)
        box('Seats',(s*.357,1.165,z+.231),(.305,.138,.114),cloth,.032)
        for i in range(6):
            box('Seats',(s*.357,.7+i*.068,z+.164),(.408,.008,.012),black)
box('Dash',(0,.825,-.673),(1.447,.204,.336),black,.039)
box('Dash',(0,.82,-.51),(1.38,.146,.032),wood,.012)
box('Dash',(-.346,.904,-.498),(.542,.226,.108),black,.027)
for x,r in [(-.52,.04),(-.414,.078),(-.246,.078),(-.139,.04)]:
    rod('Dash',(x,.921,-.45),(x,.921,-.436),r,trim,24)
    rod('Dash',(x,.921,-.434),(x,.921,-.429),r*.91,dark,24)
    for i in range(17):
        t=-2.30+i*.2875
        rod('Dash',(x+sin(t)*r*.74,.921+cos(t)*r*.74,-.427),
            (x+sin(t)*r*.84,.921+cos(t)*r*.84,-.427),.0017,dial,4)
    if r>.06:
        for i in range(5):
            t=-2.30+i*1.15
            bpy.ops.object.text_add(location=xyz((x+sin(t)*.043,.921+cos(t)*.043,-.424)),rotation=(pi/2,0,0))
            obj=bpy.context.object
            obj.data.body=str(i*(40 if x<-.33 else 2))
            obj.data.size=.014
            obj.data.align_x=obj.data.align_y='CENTER'
            obj.data.resolution_u=1
            bpy.ops.object.convert(target='MESH')
            put('Dash',obj,dial)
        name='Speed' if x<-.33 else 'RPM'
        pivots[name]=(x,.921,-.42)
        box(name,(x,.946,-.42),(.003,.061,.003),orange)
for x in [.1,.24,.5]:
    box('Dash',(x,.83,-.479),(.119,.071,.032),black)
    for i in range(4):
        box('Dash',(x,.81+.014*i,-.459),(.114,.004,.009),iron)
pivots['Wheel']=(-.35,.915,-.222)
hoop('Wheel',pivots['Wheel'],.179,.014,black)
box('Wheel',pivots['Wheel'],(.36,.041,.025),black,.009)
box('Wheel',(-.35,.917,-.204),(.116,.074,.044),black,.014)
box('Wheel',(-.35,.915,-.18),(.076,.007,.007),trim)
rod('Mirrors',(0,1.38,-.47),(0,1.274,-.419),.012,black)
box('Mirrors',(0,1.26,-.417),(.224,.072,.036),black,.012)
box('Mirrors',(0,1.26,-.398),(.209,.062,.006),iron)
box('Dash',(-.35,.77,-.396),(.124,.104,.201),black,.018)
rod('Dash',(-.35,.742,-.42),(-.35,.913,-.225),.035,black)
rod('Dash',(-.35,.803,-.34),(-.563,.88,-.314),.009,black)
rod('Dash',(-.563,.88,-.314),(-.614,.886,-.313),.014,black)
for side in [-1,1]:
    box('Seats',(side*.695,.733,-.09),(.065,.18,1.418),cloth,.01)
    box('Seats',(side*.708,.844,-.09),(.054,.034,1.58),black,.01)
    box('Roof',(side*.777,.622,1.696),(.035,.218,.43),paint)

box('FarBody',(0,.55,0),(1.6,.648,4.11),paint,.055)
box('FarBody',(0,1.13,.151),(1.36,.6,1.765),black,.163)
box('FarBody',(0,1.397,.151),(1.31,.075,1.34),paint)
for s in [-1,1]:
    box('FarBody',(s*.554,.681,-2.055),(.322,.151,.026),lens)
    box('FarBody',(s*.554,.681,2.055),(.412,.157,.026),red)
for name,parts in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    obj.name=name
    bpy.context.scene.cursor.location=xyz(pivots.get(name,(0,0,0)))
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
for far in [False,True]:
    total=sum(len(f.vertices)-2 for obj in bpy.context.scene.objects
              if obj.name.startswith('Far')==far for f in obj.data.polygons)
    print('TRIANGLES',far,total)
    assert total<=25000
bpy.ops.export_scene.gltf(filepath=sys.argv[-1],export_format='GLB',export_yup=True)

extends Node3D
## A deterministic linear film. No player controls or gameplay.
const TOTAL := 309.0
const PLANET_SHADER = preload("res://film/planet.gdshader")
const ATM_SHADER = preload("res://film/atmosphere.gdshader")
const KOVI = preload("res://assets/Kovi.glb")
const NIM = preload("res://assets/Nim.glb")
var chapters: Array
var cam: Camera3D
var stage: Node3D
var kovi: Node3D
var nim: Node3D
var ka: AnimationPlayer
var na: AnimationPlayer
var globe: Node3D
var sphere: MeshInstance3D
var atmosphere: MeshInstance3D
var ring: MeshInstance3D
var moon: MeshInstance3D
var rocks: MultiMeshInstance3D
var light: DirectionalLight3D
var rim: OmniLight3D
var pmat: ShaderMaterial
var amat: ShaderMaterial
var texture_cache: Array[Texture2D] = []
var elapsed := 0.0
var scene_start := 0.0
var current := -1
var last_line := -1
var title_label: Label
var kicker: Label
var speaker_label: Label
var subtitle: Label
var shade: ColorRect
var intro: Label
var credit: Label
var audio_player: AudioStreamPlayer
var duration := TOTAL
var start_at := 0.0
var movie_mode := false
var test_mode := false
var check_times: Array[float] = [8.,34.,100.,168.,192.,218.,267.,300.]
var check_index := 0
var check_pending := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	chapters = JSON.parse_string(FileAccess.get_file_as_string("res://film/chapitres.json"))
	for i in range(11):
		texture_cache.append(load("res://assets/planet_%s.jpg" % i))
	movie_mode = "--write-movie" in OS.get_cmdline_args()
	test_mode = "--qa" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="): start_at=float(arg.get_slice("=",1))
		if arg.begins_with("--end="): duration=float(arg.get_slice("=",1))
	elapsed=start_at
	for c in chapters:
		assert(float(c.d) > 0)
	_create_space()
	_create_globe()
	_create_stage()
	_create_overlay()
	_select_chapter(0)
	if ResourceLoader.exists("res://assets/score.ogg"):
		audio_player = AudioStreamPlayer.new()
		audio_player.stream = load("res://assets/score.ogg")
		audio_player.volume_db = -4
		add_child(audio_player)
		if not test_mode and start_at==0 and duration==TOTAL:
			audio_player.play()
	if test_mode:
		elapsed = check_times[0]
	print("FILM_READY duration=", TOTAL, "s chapters=", chapters.size(), " Kovi=",ka.get_animation_list()," Nim=",na.get_animation_list())

func _create_space() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sk := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://film/sky.gdshader")
	sk.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.48,.62,.86)
	env.ambient_light_energy = .28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28,-43,0)
	light.light_color = Color(1.0,.90,.76)
	light.light_energy = 1.05
	light.shadow_enabled = false
	add_child(light)
	rim = OmniLight3D.new()
	rim.position = Vector3(-3.0,3.8,3.2)
	rim.light_color = Color(.38,.75,1)
	rim.light_energy = .75
	rim.omni_range = 12.
	add_child(rim)
	cam = Camera3D.new()
	cam.fov = 47.
	cam.near = .1
	cam.far = 150.
	add_child(cam)
	cam.current = true
	# Small luminous stars distributed in depth, independently of the sky.
	rng.seed = 19027
	var star_mesh := SphereMesh.new()
	star_mesh.radius = .035
	star_mesh.height = .07
	star_mesh.radial_segments = 4
	star_mesh.rings = 3
	star_mesh.material = _mat(Color(.7,.82,1),true,1.3)
	var stars := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = star_mesh
	mm.instance_count = 320
	for i in range(mm.instance_count):
		var pos := Vector3(rng.randf_range(-68,68),rng.randf_range(-35,35),rng.randf_range(-110,-28))
		var s := rng.randf_range(.35,2.1)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),pos))
	stars.multimesh = mm
	add_child(stars)

func _mat(c: Color, emissive: bool = false, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .6
	if emissive:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
	return m

func _mesh(parent: Node3D, geometry: Mesh, m: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = geometry
	mi.material_override = m
	parent.add_child(mi)
	mi.position = at
	return mi

func _create_globe() -> void:
	globe = Node3D.new()
	add_child(globe)
	globe.position = Vector3(2.4,2.2,-6.8)
	var sm := SphereMesh.new()
	sm.radius = 1.
	sm.height = 2.
	sm.radial_segments = 64
	sm.rings = 32
	pmat = ShaderMaterial.new()
	pmat.shader = PLANET_SHADER
	sphere = _mesh(globe,sm,pmat)
	sphere.rotation_degrees.z = -9
	amat = ShaderMaterial.new()
	amat.shader = ATM_SHADER
	atmosphere = _mesh(globe,sm,amat)
	atmosphere.scale = Vector3.ONE*1.025
	var moonmat := ShaderMaterial.new()
	moonmat.shader = PLANET_SHADER
	moonmat.set_shader_parameter("surface_tex",texture_cache[1])
	moon = _mesh(self,sm,moonmat)
	moon.scale = Vector3.ONE*.65
	var torus := TorusMesh.new()
	torus.inner_radius = 1.26
	torus.outer_radius = 2.04
	torus.rings = 96
	torus.ring_segments = 24
	ring = _mesh(globe,torus,_mat(Color(.77,.68,.49)))
	ring.scale.y = .022
	ring.rotation_degrees = Vector3(21,0,14)
	# Saturn's multi-band disc: distinct gaps and concentric ring bands.
	var ringmat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode cull_disabled, unshaded, blend_mix, depth_draw_opaque; varying vec3 local; void vertex(){local=VERTEX;} void fragment(){float r=length(local.xz); float a=0.52+0.38*sin(r*68.0)+0.09*sin(r*193.0); if (r>1.64&&r<1.70) discard; ALBEDO=mix(vec3(.39,.30,.21),vec3(.94,.83,.63),a); ALPHA=.88;}"
	ringmat.shader = sh
	ring.material_override = ringmat
	var rm := SphereMesh.new()
	rm.radius = 1
	rm.height = 2
	rm.radial_segments = 9
	rm.rings = 6
	rm.material = _mat(Color(.42,.34,.29))
	rocks = MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = rm
	multi.instance_count = 100
	for i in range(100):
		var ang := rng.randf_range(0,TAU)
		var rad := rng.randf_range(2.8,14.)
		var pos := Vector3(cos(ang)*rad,rng.randf_range(-1.1,1.1),sin(ang)*rad)
		var s := rng.randf_range(.08,.52)
		var bas := Basis.from_euler(Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU)).scaled(Vector3(s,s*.7,s*1.2))
		multi.set_instance_transform(i,Transform3D(bas,pos))
	rocks.multimesh = multi
	add_child(rocks)
	rocks.position = Vector3(1,1,-7)

func _cyl(parent: Node3D, radius: float, height: float, at: Vector3, m: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=64
	return _mesh(parent,mesh,m,at)

func _create_stage() -> void:
	stage = Node3D.new()
	add_child(stage)
	stage.position = Vector3(-2.0,.38,1.1)
	var dark := _mat(Color(.065,.105,.17))
	dark.metallic = .72
	var steel := _mat(Color(.19,.28,.39))
	steel.metallic = .65
	var cyan := _mat(Color(.08,.68,1.0),true,1.7)
	var warm := _mat(Color(1.0,.63,.24),true,.8)
	_cyl(stage,2.25,.25,Vector3(0,-.17,0),dark)
	_cyl(stage,2.15,.095,Vector3(0,-.015,0),steel)
	_cyl(stage,2.26,.045,Vector3(0,-.09,0),cyan)
	_cyl(stage,1.82,.05,Vector3(0,.045,0),dark)
	var halo := TorusMesh.new()
	halo.inner_radius=1.81
	halo.outer_radius=1.86
	halo.rings=64
	halo.ring_segments=12
	_mesh(stage,halo,cyan,Vector3(0,.09,0))
	for i in range(12):
		var a := i*TAU/12
		var m:=BoxMesh.new()
		m.size=Vector3(.34,.035,.075)
		var b:=_mesh(stage,m,warm,Vector3(cos(a)*2.02,.04,sin(a)*2.02))
		b.rotation.y=-a
	for i in range(5):
		var a := (0.15+float(i)/4.)*PI
		_cyl(stage,.045,.56,Vector3(cos(a)*2.0,.32,-sin(a)*2),steel)
		var orb:=SphereMesh.new()
		orb.radius=.10
		orb.height=.20
		_mesh(stage,orb,cyan,Vector3(cos(a)*2.0,.63,-sin(a)*2))
	kovi = _character(KOVI,2.38,Vector3(-.72,.085,.15))
	nim = _character(NIM,1.04,Vector3(.83,1.55,.18))
	ka = _animator(kovi)
	na = _animator(nim)
	assert(ka != null and na != null)
	_play(ka,"Kovi_Idle_Breathe")
	_play(na,"Nim_Idle_Hover")
	# Guide's soft blue light, following Nim's hover.
	var nl:=OmniLight3D.new()
	nl.light_color=Color(.32,.68,1)
	nl.light_energy=.45
	nl.omni_range=3.
	nim.add_child(nl)

func _character(packed: PackedScene, h: float, at: Vector3) -> Node3D:
	var wrapper := Node3D.new()
	stage.add_child(wrapper)
	var model = packed.instantiate() as Node3D
	wrapper.add_child(model)
	var box := _bounds(model)
	var size := maxf(box.size.y,.001)
	var factor := h/size
	model.scale = Vector3.ONE*factor
	model.position = Vector3(-box.get_center().x*factor,-box.position.y*factor,-box.get_center().z*factor)
	wrapper.position = at
	return wrapper

func _bounds(n: Node3D) -> AABB:
	var acc := AABB()
	var valid := false
	for node in n.find_children("*","MeshInstance3D",true,false):
		var m := node as MeshInstance3D
		var b := n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		if not valid:
			acc=b
			valid=true
		else:
			acc=acc.merge(b)
	return acc

func _animator(n: Node) -> AnimationPlayer:
	for x in n.find_children("*","AnimationPlayer",true,false):
		return x as AnimationPlayer
	return null

func _play(p: AnimationPlayer, wanted: String) -> void:
	for a in p.get_animation_list():
		if str(a).ends_with(wanted):
			var clip := p.get_animation(a)
			clip.loop_mode = Animation.LOOP_LINEAR
			if p.current_animation != a:
				p.play(a,.33)
			return

func _label(parent: Control, pos: Vector2, dimensions: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position=pos
	l.size=dimensions
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.9))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	parent.add_child(l)
	return l

func _create_overlay() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.scale = get_viewport().get_visible_rect().size / Vector2(960,540)
	root.size=Vector2(960,540)
	canvas.add_child(root)
	var gradient := Gradient.new()
	gradient.colors=PackedColorArray([Color(0.005,.014,.032,.91),Color(.005,.014,.032,.62),Color(.005,.014,.032,0)])
	gradient.offsets=PackedFloat32Array([0,.6,1])
	var tex := GradientTexture2D.new()
	tex.gradient=gradient
	tex.fill_from=Vector2(0,1)
	tex.fill_to=Vector2(0,0)
	var lower:=TextureRect.new()
	lower.texture=tex
	lower.position=Vector2(0,390)
	lower.size=Vector2(960,150)
	lower.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(lower)
	var upper:=ColorRect.new()
	upper.color=Color(.007,.018,.039,.46)
	upper.position=Vector2(24,22)
	upper.size=Vector2(389,83)
	root.add_child(upper)
	var accent := ColorRect.new()
	accent.color=Color(.15,.80,1)
	accent.position=Vector2(24,22)
	accent.size=Vector2(4,83)
	root.add_child(accent)
	kicker=_label(root,Vector2(40,27),Vector2(490,24),13,Color(.42,.88,1))
	title_label=_label(root,Vector2(40,48),Vector2(510,50),32,Color.WHITE)
	speaker_label=_label(root,Vector2(54,408),Vector2(852,27),17,Color(.46,.86,1))
	subtitle=_label(root,Vector2(54,438),Vector2(852,84),25,Color.WHITE)
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	credit=_label(root,Vector2(680,20),Vector2(254,30),12,Color(.8,.87,.96))
	credit.text="SYNC 30 NUMÉRIQUE  /  FILM 01"
	credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var scale_note:=_label(root,Vector2(685,39),Vector2(249,25),11,Color(.70,.77,.85))
	scale_note.text="Tailles et distances non à l’échelle"
	scale_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	intro=_label(root,Vector2(40,24),Vector2(900,95),31,Color.WHITE)
	intro.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	intro.text="LES AVENTURES DE NIM\nDANS LE SYSTÈME SOLAIRE"
	shade=ColorRect.new()
	shade.position=Vector2.ZERO
	shade.size=Vector2(960,540)
	shade.color=Color(0,0,0,1)
	root.add_child(shade)

func _select_chapter(idx: int) -> void:
	current=idx
	last_line=-1
	var ch: Dictionary=chapters[idx]
	kicker.text=ch.tag
	title_label.text=ch.name
	var i: int = ch.planet
	pmat.set_shader_parameter("surface_tex",texture_cache[i])
	pmat.set_shader_parameter("glow",.56 if i==0 else .015)
	pmat.set_shader_parameter("haze",.53 if i==3 else (.23 if i in [2,5,6,7,8] else 0.))
	var palette := {0:Color(1,.43,.09),2:Color(.9,.6,.28),3:Color(.18,.48,1),5:Color(.73,.5,.32),6:Color(.9,.7,.45),7:Color(.33,.86,.89),8:Color(.2,.37,1)}
	var tint: Color=palette.get(i,Color(.6,.65,.7))
	pmat.set_shader_parameter("haze_color",tint)
	amat.set_shader_parameter("tint",tint)
	atmosphere.visible=i in [0,2,3,5,6,7,8]
	ring.visible=i in [6,7]
	ring.rotation_degrees=Vector3(26,0,17) if i==6 else Vector3(65,0,69)
	moon.visible=i in [3,5,6,8]
	rocks.visible=i==9
	globe.visible=i!=9
	var r: float = [3.25,2.25,2.7,2.85,2.5,3.65,2.75,2.65,3.05,2.,2.05][i]
	globe.scale=Vector3.ONE*r
	globe.position=Vector3(2.6,2.40,-7.3)
	light.light_color=tint.lerp(Color(1,.95,.89),.75)
	light.light_energy=1.05
	intro.visible=idx==0 or idx==chapters.size()-1

func _process(delta: float) -> void:
	if test_mode:
		if check_pending: return
		check_pending=true
		_update(elapsed)
		await RenderingServer.frame_post_draw
		var im:=get_viewport().get_texture().get_image()
		im.save_png("res://qa_%03d.png" % int(elapsed))
		check_index+=1
		if check_index>=check_times.size():
			get_tree().quit()
			return
		elapsed=check_times[check_index]
		check_pending=false
	_update(elapsed)
	if not test_mode:
		elapsed+=delta
		if elapsed>=duration:
			print("FILM_COMPLETE ",elapsed)
			get_tree().quit()

func _update(t: float) -> void:
	var idx := 0
	var start := 0.
	for i in range(chapters.size()):
		if t < start+float(chapters[i].d) or i==chapters.size()-1:
			idx=i
			break
		start+=float(chapters[i].d)
	if idx!=current:
		_select_chapter(idx)
	var ch: Dictionary=chapters[idx]
	var local := t-start
	var d: float=ch.d
	var frac:=clampf(local/d,0.,1.)
	var i: int=ch.planet
	var line:=clampi(int(frac*3),0,2)
	if line!=last_line:
		last_line=line
		var row: Array=ch.lines[line]
		speaker_label.text=row[0]
		speaker_label.add_theme_color_override("font_color",Color(.41,.88,1) if row[0]=="Nim" else Color(1,.77,.45))
		subtitle.text=row[1]
		_play(ka,"Kovi_Interact" if row[0]=="Kovi" else "Kovi_Idle_Look_Around")
		_play(na,"Nim_Curious" if row[0]=="Nim" else "Nim_Idle_Hover")
		if idx==chapters.size()-1 and line==2:
			_play(ka,"Kovi_Celebrate")
			_play(na,"Nim_Happy")
	sphere.rotation.y=t*.12
	globe.rotation.z=deg_to_rad(13. if i==7 else -3.)
	moon.position=globe.position+Vector3(cos(t*.18)*5.5,.7+sin(t*.22)*.9,sin(t*.18)*3.2)
	moon.rotation.y=t*.15
	rocks.rotation.y=t*.035
	nim.position=Vector3(.95+sin(t*1.1)*.12,1.68+sin(t*2.15)*.15,.22+sin(t*.7)*.10)
	kovi.rotation.y=sin(t*.26)*.08
	nim.rotation.y=sin(t*.6)*.28
	# Three editorial shots: host introduction, planet flyby, two-shot reaction.
	var shot:=line
	if idx==0 or idx==chapters.size()-1:
		shot=0 if line!=1 else 2
	var p: Vector3
	var look: Vector3
	if shot==1:
		stage.visible=false
		p=Vector3(4.0+sin(frac*PI)*2.0,3.4+sin(t*.1)*.5,5.7-frac*1.2)
		look=globe.position+Vector3(-.70,.1,0) if i!=9 else Vector3(1.,.5,-8.)
		cam.fov=52.
	elif shot==2:
		stage.visible=true
		p=Vector3(-.7+sin(t*.09)*.8,2.35,7.8)
		look=Vector3(-.95,1.8,-1.7)
		cam.fov=48.
	else:
		stage.visible=true
		p=Vector3(.05+sin(t*.12)*.77,2.65,8.85-frac*.4)
		look=Vector3(-.12,1.75,-1.7)
		cam.fov=48.
	cam.position=p
	cam.look_at(look)
	if idx==0:
		intro.visible=local<5.0
	elif idx==chapters.size()-1:
		intro.visible=local>d-7.5
		intro.text="FIN\nÀ BIENTÔT POUR DE NOUVELLES AVENTURES !"
		intro.add_theme_font_size_override("font_size",31)
	else:
		intro.visible=false
	title_label.visible=not intro.visible
	kicker.visible=not intro.visible
	var edge:=minf(local,d-local)
	var shot_edge:=absf(frac*3-roundf(frac*3))*d/3.
	var opacity:=maxf(0.,1.-edge/.55)
	if shot_edge<.14:
		opacity=maxf(opacity,.20*(1.-shot_edge/.14))
	shade.color=Color(.002,.006,.02,clampf(opacity,0.,1.))

class_name Stage3D
extends SubViewport
## 2.5D 場景（原型）：3D 背景／地板／平台在自己的 SubViewport 渲染，再由 Arena 的 Backdrop 畫到角色後面。
## 玩法仍是 2D：遊戲平面 = 3D 的 z=0，1 單位 = 100 px，2D 的 y 向下 → 3D 的 y 向上（y3 = -y2 / 100）。
## 攝影機每幀跟著 2D 鏡頭（中心與縮放）移動，並用 frustum offset 讓 z=0 平面與 2D 畫面逐像素對齊，
## 同時把攝影機抬高往下看，地板與平台頂面就有透視深度。

const SUPPORTED := ["lab"]
const PX := 0.01               # 2D px → 3D 單位
const FOV_Y := 40.0            # 等效垂直視角（度）
const LIFT := 2.6              # 攝影機比畫面中心高多少（單位）：越大越「俯視」
const NEAR := 0.1

var arena: Node
var cam: Camera3D
var _t := 0.0
var _pulses: Array = []        # {node, pts: PackedVector3Array, speed, u}
var _blinks: Array = []        # {mat, base: Color, rate, phase}
var _floor_y := 0.0
var L: Dictionary
var _batches := {}           # 材質 id → {st, mat}：靜態幾何依材質合併成少數網格（大幅減少繪製呼叫）
var _mats := {}


static func supports(id: String) -> bool:
	return id in SUPPORTED


func build(arena_node: Node) -> void:
	arena = arena_node
	L = arena.layout
	own_world_3d = true
	transparent_bg = false
	msaa_3d = Viewport.MSAA_DISABLED
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_floor_y = -Arena.FLOOR_Y * PX
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.near = NEAR
	cam.far = 120.0
	add_child(cam)
	_env()
	_floor()
	_platforms()
	match arena.layout_id:
		_:
			_pcb_props()
	_flush()


## 每幀：2D 鏡頭 → 3D 攝影機。center / zoom 為 Arena 畫面中心（arena px）與縮放。
func sync_camera(view_size: Vector2, center: Vector2, zoom: float) -> void:
	# 低畫質：3D 背景以 0.6 倍解析度渲染再放大（背景本來就是遠景，略糊影響小）
	var q := 0.6 if Neon.low else 1.0
	var vs := Vector2i(maxi(16, int(view_size.x * q)), maxi(16, int(view_size.y * q)))
	if size != vs:
		size = vs
	var h := view_size.y / zoom * PX                   # z=0 平面上可見高度（單位）
	var d := (h * 0.5) / tan(deg_to_rad(FOV_Y * 0.5))   # 攝影機到 z=0 的距離
	cam.position = Vector3(center.x * PX, -center.y * PX + LIFT, d)
	# 視錐體：近平面上高度 = NEAR * h / d；往下偏移，讓 z=0 的畫面中心仍在螢幕中心
	cam.size = NEAR * h / d
	cam.frustum_offset = Vector2(0, -LIFT * NEAR / d)


func _process(delta: float) -> void:
	_t += delta
	for p in _pulses:
		p.u = fposmod(p.u + delta * p.speed, 1.0)
		(p.node as Node3D).position = _along(p.pts, p.u)
	for b in _blinks:
		var k := 0.55 + 0.45 * sin(_t * b.rate + b.phase)
		(b.mat as StandardMaterial3D).albedo_color = Color(b.base * k, 1.0)


# ---------- 場景組件 ----------

func _env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(L.sky_top)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(L.neon).lerp(Color(0.6, 0.7, 0.8), 0.6)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(0.85, 0.95, 1.0)
	add_child(sun)
	# 遠方地平線光牆（垂直漸層）
	var glow := _gradient_quad(Vector2(90, 14), Color(L.neon, 0.0), Color(L.neon, 0.35))
	glow.position = Vector3(6.4, _floor_y + 7.0, -46)
	add_child(glow)


func _floor() -> void:
	var neon := Color(L.neon)
	# PCB 基板 + 格線：一個平面 + shader（取代上百條細方塊）
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(93, 52)
	fl.mesh = pm
	fl.position = Vector3(6.4, _floor_y, -22)
	var sm := ShaderMaterial.new()
	sm.shader = _floor_shader()
	sm.set_shader_parameter("base", Color(L.floor).lightened(0.05))
	sm.set_shader_parameter("line_col", neon)
	fl.material_override = sm
	add_child(fl)
	# 前緣亮線（對齊 2D 地板線）
	_line(Vector3(-40, _floor_y + 0.01, 0.02), Vector3(53, _floor_y + 0.01, 0.02), 0.06, Color(L.edge), true)


func _platforms() -> void:
	var edge := Color(L.edge)
	for r in L.platforms:
		var rr: Rect2 = r
		var depth := 1.0
		var x0 := rr.position.x * PX
		var x1 := rr.end.x * PX
		var top := -rr.position.y * PX
		var bot := -rr.end.y * PX
		# 平台本體：前面對齊 z=0，往後延伸
		_sbox(Vector3(x1 - x0, top - bot, depth), Vector3((x0 + x1) * 0.5, (top + bot) * 0.5, -depth * 0.5),
			_mat(Color(L.sky_top).lightened(0.16)))
		# 頂面霓虹框
		_line(Vector3(x0, top + 0.01, -depth), Vector3(x1, top + 0.01, -depth), 0.04, Color(edge, 0.7), true)
		_line(Vector3(x0, top + 0.01, 0), Vector3(x0, top + 0.01, -depth), 0.04, Color(edge, 0.7), true)
		_line(Vector3(x1, top + 0.01, 0), Vector3(x1, top + 0.01, -depth), 0.04, Color(edge, 0.7), true)
		# 支柱（落到地板）+ 落地光點
		for px in [x0 + 0.25, x1 - 0.25]:
			var h := bot - _floor_y
			_sbox(Vector3(0.1, h, 0.1), Vector3(px, _floor_y + h * 0.5, -depth + 0.25), _mat(Color(L.trace).darkened(0.3)))


## PCB 實驗室：晶片、電容、電阻、走線與流動光點、遠方示波器螢幕。
func _pcb_props() -> void:
	var neon := Color(L.neon)
	var trace := Color(L.trace).lightened(0.25)
	var y0 := _floor_y
	# 中央大晶片（CPU）
	_chip(Vector3(6.4, y0, -15), Vector2(5.0, 5.0), 0.7, 10, neon)
	# 左右小晶片
	_chip(Vector3(-1.2, y0, -9), Vector2(2.4, 1.6), 0.45, 5, Color("#ffc94a"))
	_chip(Vector3(14.2, y0, -9), Vector2(2.4, 1.6), 0.45, 5, Color("#ffc94a"))
	_chip(Vector3(1.6, y0, -22), Vector2(3.2, 2.2), 0.5, 6, neon)
	_chip(Vector3(11.4, y0, -23), Vector2(3.2, 2.2), 0.5, 6, neon)
	# 電解電容（直立圓柱）
	for p in [Vector3(-3.6, y0, -4.5), Vector3(16.6, y0, -4.5), Vector3(-0.8, y0, -14), Vector3(13.8, y0, -15)]:
		_capacitor(p, 0.55, 2.4)
	# 電阻（橫躺圓柱 + 色環）
	_resistor(Vector3(2.4, y0, -5.5))
	_resistor(Vector3(10.4, y0, -5.5))
	# 走線（地板上的亮線）+ 流動光點
	var traces := [
		[Vector3(3.9, 0, -15), Vector3(1.0, 0, -15), Vector3(-0.2, 0, -12), Vector3(-0.2, 0, -9.8)],
		[Vector3(8.9, 0, -15), Vector3(11.8, 0, -15), Vector3(13.0, 0, -12), Vector3(13.0, 0, -9.8)],
		[Vector3(5.4, 0, -12.5), Vector3(5.4, 0, -7), Vector3(3.2, 0, -5.5)],
		[Vector3(7.4, 0, -12.5), Vector3(7.4, 0, -7), Vector3(9.6, 0, -5.5)],
		[Vector3(5.4, 0, -17.5), Vector3(5.4, 0, -20), Vector3(3.2, 0, -22)],
		[Vector3(7.4, 0, -17.5), Vector3(7.4, 0, -20), Vector3(9.8, 0, -23)],
		[Vector3(-2.4, 0, -9), Vector3(-6, 0, -9), Vector3(-8, 0, -6), Vector3(-8, 0, 1)],
		[Vector3(15.4, 0, -9), Vector3(19, 0, -9), Vector3(21, 0, -6), Vector3(21, 0, 1)],
	]
	var k := 0
	for tr in traces:
		var pts := PackedVector3Array()
		for v in tr:
			pts.append(Vector3(v.x, y0 + 0.012, v.z))
		for i in pts.size() - 1:
			_line(pts[i], pts[i + 1], 0.09, Color(trace, 0.9), true)
		_glow_dot(pts[pts.size() - 1], trace.lightened(0.3), 0.14)
		var dot := _glow_dot(pts[0], neon.lightened(0.4), 0.11)
		_pulses.append({"node": dot, "pts": pts, "speed": 0.22 + 0.05 * (k % 3), "u": k * 0.37})
		k += 1
	# 遠方示波器螢幕（shader 畫流動正弦波）
	var scope := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12, 4.5)
	scope.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = _scope_shader()
	sm.set_shader_parameter("col", neon)
	scope.material_override = sm
	scope.position = Vector3(6.4, y0 + 5.5, -34)
	add_child(scope)
	_sbox(Vector3(12.6, 5.1, 0.3), Vector3(6.4, y0 + 5.5, -34.2), _mat(Color(L.sky_top).lightened(0.1)))
	_sbox(Vector3(0.3, 3.2, 0.3), Vector3(6.4, y0 + 1.6, -34.3), _mat(Color(L.sky_top).lightened(0.1)))


func _chip(base: Vector3, sz: Vector2, h: float, pins: int, accent: Color) -> void:
	_sbox(Vector3(sz.x, h, sz.y), base + Vector3(0, h * 0.5 + 0.08, 0), _mat(Color("#14171c")))
	# 頂面標示燈條（閃爍）
	var m := _mat(accent, true).duplicate() as StandardMaterial3D
	_blinks.append({"mat": m, "base": accent, "rate": 2.0 + sz.x * 0.3, "phase": base.x})
	var strip := _box(Vector3(sz.x * 0.6, 0.02, 0.12), base + Vector3(0, h + 0.09, 0), m)
	add_child(strip)
	# 接腳（左右兩側）
	var pin := _mat(Color("#b9c2cc"))
	for i in pins:
		var z := base.z - sz.y * 0.5 + (i + 0.5) * sz.y / pins
		_sbox(Vector3(0.35, 0.06, 0.12), Vector3(base.x - sz.x * 0.5 - 0.12, base.y + 0.05, z), pin)
		_sbox(Vector3(0.35, 0.06, 0.12), Vector3(base.x + sz.x * 0.5 + 0.12, base.y + 0.05, z), pin)


func _capacitor(base: Vector3, r: float, h: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	_emit(c, Transform3D(Basis(), base + Vector3(0, h * 0.5, 0)), _mat(Color("#2a3d8f")))
	# 頂蓋 + 極性條
	var cc := CylinderMesh.new()
	cc.top_radius = r * 0.98
	cc.bottom_radius = r * 0.98
	cc.height = 0.04
	cc.radial_segments = 20
	_emit(cc, Transform3D(Basis(), base + Vector3(0, h + 0.02, 0)), _mat(Color("#c9d2dc")))
	_sbox(Vector3(0.12, h * 0.9, 0.05), base + Vector3(0, h * 0.5, r + 0.01), _mat(Color("#dfe6ff")))


func _resistor(base: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.22
	c.bottom_radius = 0.22
	c.height = 1.4
	c.radial_segments = 14
	_emit(c, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0)), base + Vector3(0, 0.3, 0)), _mat(Color("#d8c39a")))
	var bands := [Color("#8b4513"), Color("#111111"), Color("#ff3b30"), Color("#ffd23f")]
	for i in bands.size():
		_sbox(Vector3(0.08, 0.46, 0.46), base + Vector3(-0.4 + i * 0.24, 0.3, 0), _mat(bands[i]))
	_line(base + Vector3(-0.7, 0.3, 0), base + Vector3(-1.2, 0.02, 0), 0.04, Color("#b9c2cc"), false)
	_line(base + Vector3(0.7, 0.3, 0), base + Vector3(1.2, 0.02, 0), 0.04, Color("#b9c2cc"), false)


# ---------- 小工具 ----------

func _mat(c: Color, unshaded: bool = false) -> StandardMaterial3D:
	var key := "m%s%s" % [c.to_html(), unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	_mats[key] = m
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 0.85
	return m


func _add_mat(c: Color) -> StandardMaterial3D:
	var key := "a%s" % c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	_mats[key] = m
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	m.no_depth_test = false
	return m


## 靜態方塊：併入同材質的合併網格。
func _sbox(sz: Vector3, pos: Vector3, m: Material) -> void:
	var b := BoxMesh.new()
	b.size = sz
	_emit(b, Transform3D(Basis(), pos), m)


func _emit(mesh: Mesh, xf: Transform3D, m: Material) -> void:
	var key := m.get_instance_id()
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = {"st": st, "mat": m}
	(_batches[key].st as SurfaceTool).append_from(mesh, 0, xf)


func _flush() -> void:
	for key in _batches:
		var mi := MeshInstance3D.new()
		mi.mesh = (_batches[key].st as SurfaceTool).commit()
		mi.material_override = _batches[key].mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_batches.clear()


func _box(sz: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 3D 霓虹線：細長方塊（本色）+ glow 時外加一條較寬的加法混色光暈。
func _line(a: Vector3, b: Vector3, w: float, col: Color, glow: bool) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.001:
		return
	var mid := (a + b) * 0.5
	var basis := Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.FORWARD)
	var bm := BoxMesh.new()
	bm.size = Vector3(w, w * 0.4, len)
	_emit(bm, Transform3D(basis, mid), _add_mat(col) if col.a < 0.99 else _mat(col, true))
	if glow and not Neon.low:
		var hm := BoxMesh.new()
		hm.size = Vector3(w * 4.0, w * 0.3, len + w * 2.0)
		_emit(hm, Transform3D(basis, mid), _add_mat(Color(col, 0.18 * col.a)))


func _glow_dot(p: Vector3, col: Color, r: float) -> Node3D:
	var root := Node3D.new()
	root.position = p
	var core := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	core.mesh = s
	core.material_override = _mat(col, true)
	root.add_child(core)
	if not Neon.low:
		# 光暈：面向鏡頭的發光片（放射漸層貼圖，加法混色）
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 7.0, r * 7.0)
		halo.mesh = q
		var m := _add_mat(Color(col, 0.7)).duplicate() as StandardMaterial3D
		m.albedo_texture = Neon.glow_tex()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		halo.material_override = m
		root.add_child(halo)
	add_child(root)
	return root


func _gradient_quad(sz: Vector2, top: Color, bottom: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var v := [Vector3(-hx, hy, 0), Vector3(hx, hy, 0), Vector3(hx, -hy, 0), Vector3(-hx, -hy, 0)]
	var c := [top, top, bottom, bottom]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(c[i])
		st.add_vertex(v[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _add_mat(Color.WHITE).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	return mi


func _along(pts: PackedVector3Array, u: float) -> Vector3:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var d := u * total
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return pts[pts.size() - 1]


## 地板：基板色 + 反鋸齒格線（越遠越淡）。
func _floor_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded;
uniform vec4 base : source_color;
uniform vec4 line_col : source_color;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 c = vec2((wp.x - 0.4) / 1.8, wp.z / 2.0);
	vec2 g = abs(fract(c - 0.5) - 0.5) / fwidth(c);
	float line = 1.0 - min(min(g.x, g.y), 1.0);
	float fade = clamp(1.0 + wp.z / 46.0, 0.0, 1.0);
	ALBEDO = base.rgb + line_col.rgb * line * 0.22 * fade;
}
"""
	return s


func _scope_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded;
uniform vec4 col : source_color;
void fragment() {
	vec2 uv = UV;
	float y = 0.5 + 0.28 * sin(uv.x * 18.0 + TIME * 2.5) * (0.6 + 0.4 * sin(TIME * 0.7));
	float d = abs(uv.y - y);
	float line = smoothstep(0.03, 0.0, d) + 0.35 * smoothstep(0.12, 0.0, d);
	float grid = step(0.97, fract(uv.x * 10.0)) * 0.12 + step(0.95, fract(uv.y * 4.0)) * 0.12;
	ALBEDO = vec3(0.01, 0.03, 0.03) + col.rgb * (line + grid);
}
"""
	return s

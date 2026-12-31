extends Node3D

const WARMUP := 60      # when taking a measurment, skip this many frames
const SAMPLES := 300    # measure for this many frames
const KEYS := ["objects", "draw_calls", "primitives", "cpu_ms", "gpu_ms", "frame_ms"]

var count := 2000
var camera_angle := 0.0
var see_through := false
var camera: Camera3D
var wall: MeshInstance3D
var hud: Label
var objects_root: Node3D
var solid := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()

var bench_phase := -1   # -1 = isnt running, 0 = withought culling, 1 = with culling
var bench_frame := 0
var bench_sum := {}
var bench_result := []
var bench_text := "S = zaženi meritev"
var culling_before := true

func _ready():
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().use_occlusion_culling = true
	_build_world()
	_build_objects()
	_build_hud()

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m

func _mesh(mesh: Mesh, material: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _place_camera():
	var target := Vector3(0, 8, 0)
	camera.position = target + Vector3(sin(camera_angle), 0, cos(camera_angle)) * 40.0
	camera.look_at(target)


func _build_world():
	camera = Camera3D.new()
	add_child(camera)
	_place_camera()

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	add_child(light)

	var ground := PlaneMesh.new()
	ground.size = Vector2(120, 120)
	_mesh(ground, _material(Color(0.25, 0.27, 0.3)), Vector3.ZERO, self)

	solid.albedo_color = Color(0.6, 0.35, 0.25)
	glass.albedo_color = Color(0.3, 0.6, 1.0, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var size := Vector3(32, 14, 1)
	var box := BoxMesh.new()
	box.size = size
	wall = _mesh(box, solid, Vector3(0, 7, 0), self)

	# Occluder dictates a shape behind which objects cannot be seen, we kepe it sepeare from the actual wall so we can hide the wall but keep the objects behind hidden
	var occluder := OccluderInstance3D.new()
	var shape := BoxOccluder3D.new()
	shape.size = size
	occluder.occluder = shape
	occluder.position = wall.position
	add_child(occluder)

func _build_objects():
	if objects_root:
		objects_root.free()
	objects_root = Node3D.new()
	add_child(objects_root)

	var sphere := SphereMesh.new()
	var cylinder := CylinderMesh.new()
	var meshes: Array[Mesh] = [BoxMesh.new(), sphere, cylinder]
	var materials := [_material(Color.ORANGE), _material(Color.LIME_GREEN), _material(Color.DEEP_PINK)]

	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in count:
		var pos := Vector3(rng.randf_range(-14, 14), rng.randf_range(1, 9), rng.randf_range(-35, -4))
		_mesh(meshes[i % 3], materials[i % 3], pos, objects_root)

func _build_hud():
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(10, 10)
	layer.add_child(panel)
	hud = Label.new()
	panel.add_child(hud)

func _info(rid: RID, what: RenderingServer.ViewportRenderInfo) -> int:
	return RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what)

func _stats() -> Dictionary:
	var rid := get_viewport().get_viewport_rid()
	return {
		"objects": _info(rid, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
		"draw_calls": _info(rid, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"primitives": _info(rid, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(),
		"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"frame_ms": get_process_delta_time() * 1000.0,
	}

func _process(delta):
	if bench_phase < 0:
		camera_angle += Input.get_axis("ui_left", "ui_right") * delta
		_place_camera()

	var s := _stats()
	if bench_phase >= 0:
		_bench_step(s)

	hud.text = "Occlusion culling: %s\nObjekti v sceni: %d\n\n" % [
		"VKLOPLJEN" if get_viewport().use_occlusion_culling else "IZKLOPLJEN",  count]
	hud.text += "Izrisani objekti: %d\nDraw calls: %d\nPrimitivi (trikotniki): %d\n" % [
		s.objects, s.draw_calls, s.primitives]
	hud.text += "CPU izris: %.2f ms\nGPU izris: %.2f ms\nFPS: %d\n\n" % [
		s.cpu_ms, s.gpu_ms, Engine.get_frames_per_second()]
	hud.text += "O = culling   T = prozorna stena\n←/→ = premik kamere   ↑/↓ = ±500 objektov\n\n" + bench_text

func _unhandled_key_input(event):
	if not event.pressed or event.echo or bench_phase >= 0:
		return
	match event.keycode:
		KEY_O:
			get_viewport().use_occlusion_culling = not get_viewport().use_occlusion_culling
		KEY_T:
			see_through = not see_through
			wall.material_override = glass if see_through else solid
		KEY_UP:
			count = mini(count + 500, 10000)
			_build_objects()
		KEY_DOWN:
			count = maxi(count - 500, 500)
			_build_objects()
		KEY_S:
			culling_before = get_viewport().use_occlusion_culling
			bench_result.clear()
			_bench_start(0)

func _bench_start(phase: int):
	bench_phase = phase
	bench_frame = 0
	for k in KEYS:
		bench_sum[k] = 0.0
	get_viewport().use_occlusion_culling = phase == 1
	bench_text = "Merim %d/2 ..." % (phase + 1)

func _bench_step(s: Dictionary):
	bench_frame += 1
	if bench_frame <= WARMUP:
		return
	for k in KEYS:
		bench_sum[k] += s[k]
	if bench_frame < WARMUP + SAMPLES:
		return
	var avg := {}
	for k in KEYS:
		avg[k] = bench_sum[k] / SAMPLES
	bench_result.append(avg)
	if bench_phase == 0:
		_bench_start(1)
	else:
		_bench_finish()

func _bench_finish():
	bench_phase = -1
	get_viewport().use_occlusion_culling = culling_before
	var file := FileAccess.open("user://rezultati%d.csv" % [count], FileAccess.WRITE)
	file.store_line("culling,count," + ",".join(KEYS))
	bench_text = "Rezultat (brez -> s cullingom):"
	for i in 2:
		var row := [["ne", "da"][i], str(count)]
		for k in KEYS:
			row.append("%.3f" % bench_result[i][k])
		file.store_line(",".join(row))
	for k in KEYS:
		bench_text += "\n%s: %.2f -> %.2f" % [k, bench_result[0][k], bench_result[1][k]]
	file.close()
	bench_text += "\nShranjeno v rezultati%d.csv" % [count]
	print(ProjectSettings.globalize_path("user://rezultati%d.csv" % [count]))
	print(bench_text)

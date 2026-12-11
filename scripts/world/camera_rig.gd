extends Node3D
## Ustten hafif acili izometrik kamera: surukle = kaydir, sikistir/tekerlek = yakinlastir.
## Zoom'a bagli sinirlar, yumusak takip ve alt panel acilinca kadraj kaydirma.

var camera: Camera3D
var target := Vector3(-0.4, 0.0, 0.6)
var distance := 30.0
var yaw_deg := 24.0
var elevation_deg := 56.0
var min_dist := 14.0
var max_dist := 36.0
var sheet_factor := 0.0   # 0..1: alt panel acikken kadraji yukari kaydirir

var _t := Vector3(-0.4, 0.0, 0.6)
var _d := 42.0            # acilista uzaktan yaklasma animasyonu


func _ready() -> void:
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 34.0
	camera.near = 1.0
	camera.far = 160.0
	add_child(camera)
	camera.make_current()
	_apply()


func _process(delta: float) -> void:
	var k := 1.0 - exp(-7.0 * delta)
	_t = _t.lerp(target, k)
	_d = lerpf(_d, distance, 1.0 - exp(-3.0 * delta))
	_apply()


func _apply() -> void:
	var yaw := deg_to_rad(yaw_deg)
	var el := deg_to_rad(elevation_deg)
	var toward := Vector3(sin(yaw), 0.0, cos(yaw))
	var focus := _t + toward * (_d * 0.2 * sheet_factor)
	var offset := Vector3(toward.x * cos(el), sin(el), toward.z * cos(el)) * _d
	camera.position = focus + offset
	camera.look_at(focus, Vector3.UP)


func pan(px: Vector2, viewport_w: float) -> void:
	var yaw := deg_to_rad(yaw_deg)
	var width := 2.0 * _d * tan(deg_to_rad(camera.fov) * 0.5)
	var pp := width / maxf(viewport_w, 1.0)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	target += -right * px.x * pp + fwd * px.y * pp / sin(deg_to_rad(elevation_deg))
	_clamp()


func zoom_by(factor: float) -> void:
	distance = clampf(distance * factor, min_dist, max_dist)
	_clamp()


func _clamp() -> void:
	var t := inverse_lerp(max_dist, min_dist, distance)
	var rx := lerpf(2.0, 7.5, t)
	var rz := lerpf(2.0, 7.0, t)
	target.x = clampf(target.x, -rx, rx)
	target.z = clampf(target.z, 0.6 - rz, 0.6 + rz)
	target.y = 0.0


func reset_view() -> void:
	target = Vector3(-0.4, 0.0, 0.6)
	distance = 30.0

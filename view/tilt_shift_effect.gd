class_name TiltShiftEffect
extends CompositorEffect
## The tilt-shift lens drawn (docs/specs/tilt-shift.md): after transparent
## geometry the picture is halved, blurred across then down by each
## pixel's TiltShiftLens.weight, and laid back over the picture where that
## weight is above 0, through view/shaders/tilt_shift.glsl. Look frames the
## lens on the main thread each frame and hands its numbers over in one
## array the render thread reads whole (safe under the Safe thread model,
## where the render callback runs on the main thread; a separate render
## thread would want a lock here). The color buffer must take storage
## writes, as Forward+'s does; the Mobile renderer's does not (backlog 20),
## and there the lens stays off.

## The shader's passes (view/shaders/tilt_shift.glsl).
enum Mode { HALVE, BLUR, LAY }

const SHADER := "res://view/shaders/tilt_shift.glsl"
const CONTEXT := &"tilt_shift"
const HALF_A := &"half_a"
const HALF_B := &"half_b"
const GROUP := 8

const BEGIN := "tilt_shift begin"
const END := "tilt_shift end"

var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()
var _sampler := RID()
var _linear := RID()
## focus_y, band_half, falloff, near, far, depth_front, depth_back,
## in_band_depth, strength; empty when the lens is off.
var _lens := PackedFloat32Array()
## Set on the render thread when the color buffer refused storage writes.
var _refused := false


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_build)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd != null:
		if _shader.is_valid():
			_rd.free_rid(_shader)
		if _sampler.is_valid():
			_rd.free_rid(_sampler)
		if _linear.is_valid():
			_rd.free_rid(_linear)


## Takes this frame's lens (main thread).
func show_lens(lens: TiltShiftLens) -> void:
	if lens.strength <= 0.0:
		_lens = PackedFloat32Array()
		return
	_lens = PackedFloat32Array(
		[
			lens.focus_y,
			lens.band_half,
			TiltShiftLens.FALLOFF,
			lens.near,
			minf(lens.far, 1e9),
			TiltShiftLens.DEPTH_FRONT,
			TiltShiftLens.DEPTH_BACK,
			TiltShiftLens.IN_BAND_DEPTH,
			lens.strength,
		]
	)


## The GPU time the lens's passes took in the last frame whose timestamps
## have come back (ms), or -1 when it did not draw.
func gpu_ms() -> float:
	var rd := RenderingServer.get_rendering_device()
	if rd == null:
		return -1.0
	var begin := -1
	var end := -1
	for i in rd.get_captured_timestamps_count():
		var label := rd.get_captured_timestamp_name(i)
		if label == BEGIN:
			begin = rd.get_captured_timestamp_gpu_time(i)
		elif label == END:
			end = rd.get_captured_timestamp_gpu_time(i)
	if begin < 0 or end < begin:
		return -1.0
	return (end - begin) / 1e6  # ns


## Whether the lens can draw on this renderer.
func can_draw() -> bool:
	return _pipeline.is_valid() and not _refused


func _build() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var file: RDShaderFile = load(SHADER)
	_shader = _rd.shader_create_from_spirv(file.get_spirv())
	if not _shader.is_valid():
		return
	_pipeline = _rd.compute_pipeline_create(_shader)
	var state := RDSamplerState.new()
	state.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	_sampler = _rd.sampler_create(state)
	var smooth := RDSamplerState.new()
	smooth.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	smooth.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	smooth.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	smooth.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_linear = _rd.sampler_create(smooth)


func _render_callback(_type: int, data: RenderData) -> void:
	var lens := _lens
	if lens.is_empty() or not _pipeline.is_valid() or _refused:
		return
	var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var scene: RenderSceneData = data.get_render_scene_data()
	if buffers == null or scene == null:
		return
	var size := buffers.get_internal_size()
	if size.x < 2 or size.y < 2:
		return
	var usage := _rd.texture_get_format(buffers.get_color_layer(0)).usage_bits
	if usage & RenderingDevice.TEXTURE_USAGE_STORAGE_BIT == 0:
		_refused = true
		return
	var half := Vector2i(size.x >> 1, size.y >> 1)
	if (
		buffers.has_texture(CONTEXT, HALF_A)
		and Vector2i(buffers.get_texture_slice_size(CONTEXT, HALF_A, 0)) != half
	):
		buffers.clear_context(CONTEXT)
	if not buffers.has_texture(CONTEXT, HALF_A):
		for tex_name: StringName in [HALF_A, HALF_B]:
			buffers.create_texture(
				CONTEXT,
				tex_name,
				RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
				(
					RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
					| RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
				),
				RenderingDevice.TEXTURE_SAMPLES_1,
				half,
				buffers.get_view_count(),
				1,
				true,
				false
			)
	var max_px := TiltShiftLens.max_blur_px(size.y)
	_rd.capture_timestamp(BEGIN)
	for v in buffers.get_view_count():
		var color := buffers.get_color_layer(v)
		var depth := buffers.get_depth_layer(v)
		var a := buffers.get_texture_slice(CONTEXT, HALF_A, v, 0, 1, 1)
		var b := buffers.get_texture_slice(CONTEXT, HALF_B, v, 0, 1, 1)
		var inv := scene.get_view_projection(v).inverse()
		var z_rows := PackedFloat32Array([inv.z.z, inv.w.z, inv.z.w, inv.w.w])
		_pass(color, a, depth, z_rows, half, Vector2.ZERO, lens, max_px * 0.5, Mode.HALVE)
		_pass(a, b, depth, z_rows, half, Vector2(1.0, 0.0), lens, max_px * 0.5, Mode.BLUR)
		_pass(b, a, depth, z_rows, half, Vector2(0.0, 1.0), lens, max_px * 0.5, Mode.BLUR)
		_pass(a, color, depth, z_rows, size, Vector2.ZERO, lens, max_px, Mode.LAY)
	_rd.capture_timestamp(END)


## One dispatch of the shader over a `size` picture, reading `src` and
## writing `dst`.
func _pass(
	src: RID,
	dst: RID,
	depth: RID,
	z_rows: PackedFloat32Array,
	size: Vector2i,
	dir: Vector2,
	lens: PackedFloat32Array,
	max_px: float,
	mode: Mode
) -> void:
	var a := RDUniform.new()
	a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	a.binding = 0
	a.add_id(_linear)
	a.add_id(src)
	var b := RDUniform.new()
	b.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	b.binding = 1
	b.add_id(dst)
	var c := RDUniform.new()
	c.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	c.binding = 2
	c.add_id(_sampler)
	c.add_id(depth)
	var uniforms := UniformSetCacheRD.get_cache(_shader, 0, [a, b, c])
	var push := PackedFloat32Array()
	push.append_array(z_rows)
	push.append_array(PackedFloat32Array([size.x, size.y, dir.x, dir.y, z_rows[3]]))
	push.append_array(lens.slice(0, 8))
	push.append_array(PackedFloat32Array([max_px, lens[8], float(mode)]))
	var bytes := push.to_byte_array()
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, uniforms, 0)
	_rd.compute_list_set_push_constant(list, bytes, bytes.size())
	_rd.compute_list_dispatch(list, ceili(size.x / float(GROUP)), ceili(size.y / float(GROUP)), 1)
	_rd.compute_list_end()

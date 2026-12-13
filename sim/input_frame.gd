class_name InputFrame
extends RefCounted
## One player's intent for one sim tick: the only thing that crosses from
## devices into the sim. `move` is a world-space XZ direction (the app turns
## stick and camera into it), quantized to 1/127 so a replay stores bytes and
## plays back bit-identical.

## SNIFF, MARK and DIG are dog business (docs/specs/dog-business.md).
enum Act { SPRINT = 1, PLANT = 2, SNIFF = 4, MARK = 8, DIG = 16 }

const QUANT := 127.0
const BYTES := 3

var move := Vector2.ZERO
var buttons := 0


static func make(move_xz: Vector2, button_bits: int = 0) -> InputFrame:
	var f := InputFrame.new()
	var m := move_xz.limit_length(1.0)
	f.move = Vector2(roundf(m.x * QUANT) / QUANT, roundf(m.y * QUANT) / QUANT)
	f.buttons = button_bits
	return f


func held(act: Act) -> bool:
	return buttons & act != 0


## Three bytes: x and y as signed bytes, then the button bits.
func to_bytes() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(BYTES)
	b.encode_s8(0, int(roundf(move.x * QUANT)))
	b.encode_s8(1, int(roundf(move.y * QUANT)))
	b.encode_u8(2, buttons)
	return b


static func from_bytes(b: PackedByteArray, offset: int) -> InputFrame:
	var f := InputFrame.new()
	f.move = Vector2(b.decode_s8(offset) / QUANT, b.decode_s8(offset + 1) / QUANT)
	f.buttons = b.decode_u8(offset + 2)
	return f

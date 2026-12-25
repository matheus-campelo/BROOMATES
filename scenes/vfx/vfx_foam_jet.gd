class_name FoamJet
extends VfxEffect
## The foam of the arcane extinguisher: soft violet-white puffs that shoot out along +Z,
## swell and stay behind.
##
## Tree: FoamJet (Node3D, vfx_foam_jet.tscn) > Foam (GPUParticles3D)

const COLOR: Color = Color(0.93, 0.9, 1.0, 0.9)
const PUFFS: int = 40
const LIFETIME_S: float = 0.7
const SPEED: float = 6.5
const SIZE_M: float = 0.5
## The jet points anywhere, so the puffs fade out this close to what they run into. The
## floor would cut them off with a hard edge.
const FADE_M: float = 0.35

var _foam: GPUParticles3D


func _build() -> void:
	_foam = _make_dust(&"Foam", PUFFS, LIFETIME_S, false,
			_make_dust_process(Vector3.BACK, 13.0, SPEED, COLOR), SIZE_M, COLOR)
	_foam.position = Vector3.ZERO
	var puff: StandardMaterial3D = (_foam.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	puff.proximity_fade_enabled = true
	puff.proximity_fade_distance = FADE_M


func set_blowing(is_blowing: bool) -> void:
	_foam.emitting = is_blowing

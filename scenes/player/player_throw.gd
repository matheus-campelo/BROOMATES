class_name PlayerThrow
extends RefCounted
## Carga do arremesso (extraido de player_hands.gd pelo teto de linhas):
## maquina de estados pura do segurar-pra-forca. As maos alimentam com
## o snapshot (held/edge do PlayerInput via arbitro) e executam o
## resultado; velocidade/direcao continuam nas maos (mira da camera).

enum Result { NONE, STARTED, CHARGING, RELEASE }

var charging: bool = false
var charge: float = 0.0


## Avanca um tick. holding=false cancela sem soltar (tombo/embarque).
func update(delta: float, holding: bool, held: bool, edge: bool,
		charge_time: float) -> Result:
	if not holding:
		cancel()
		return Result.NONE
	if edge:
		charging = true
		charge = 0.0
		return Result.STARTED
	if charging:
		if held:
			charge = minf(1.0, charge + delta / maxf(charge_time, 0.05))
			return Result.CHARGING
		charging = false
		return Result.RELEASE
	return Result.NONE


## Cancela a carga; true se havia carga p/ avisar o HUD.
func cancel() -> bool:
	if not charging:
		return false
	charging = false
	charge = 0.0
	return true

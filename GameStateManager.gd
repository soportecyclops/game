extends Node
## Autoload Singleton: GameStateManager
## Register as Autoload named "GameState" in Project Settings.

signal tension_threshold_reached(new_level: float)
signal regime_changed(new_regime_type: String)
signal era_advanced(new_year: int)
signal treasury_changed(new_value: float)
signal political_capital_changed(new_value: float)

enum RegimeType { DEMOCRACY, AUTOCRACY, TOTALITARIANISM }

@export var game_year: int = 1800
@export var global_tension: float = 0.0
@export var player_political_capital: float = 100.0
@export var player_treasury: float = 1000.0

## Regime Vector: x = Democracy, y = Autocracy, z = Totalitarianism. Always normalized (sum = 1.0).
var regime_vector: Vector3 = Vector3(1.0, 0.0, 0.0)
var current_regime_type: RegimeType = RegimeType.DEMOCRACY

const TENSION_THRESHOLDS: Array[float] = [25.0, 50.0, 75.0, 90.0]
var _last_tension_threshold_index: int = -1

const STATE_CAPACITY_MODIFIERS := {
	RegimeType.DEMOCRACY: {"policy_speed": 0.8, "unrest_resistance": 0.7, "surveillance": 0.3},
	RegimeType.AUTOCRACY: {"policy_speed": 1.1, "unrest_resistance": 1.0, "surveillance": 0.7},
	RegimeType.TOTALITARIANISM: {"policy_speed": 1.4, "unrest_resistance": 1.3, "surveillance": 1.0},
}

func _ready() -> void:
	evaluate_regime_drift()

func advance_era(years: int = 1) -> void:
	game_year = clampi(game_year + years, 1800, 2026)
	era_advanced.emit(game_year)

func modify_tension(delta: float) -> void:
	global_tension = clampf(global_tension + delta, 0.0, 100.0)
	_check_tension_threshold()

func _check_tension_threshold() -> void:
	for i in range(TENSION_THRESHOLDS.size() - 1, -1, -1):
		if global_tension >= TENSION_THRESHOLDS[i] and i > _last_tension_threshold_index:
			_last_tension_threshold_index = i
			tension_threshold_reached.emit(TENSION_THRESHOLDS[i])
			return
	if global_tension < TENSION_THRESHOLDS[0]:
		_last_tension_threshold_index = -1

func modify_treasury(delta: float) -> void:
	player_treasury += delta
	treasury_changed.emit(player_treasury)

func modify_political_capital(delta: float) -> void:
	player_political_capital = clampf(player_political_capital + delta, 0.0, 1000.0)
	political_capital_changed.emit(player_political_capital)

## Shifts the regime_vector toward a target influence (e.g. from a policy's regime_weight)
## and re-normalizes it. Should be called by PolicyTree.apply_policy().
func drift_regime(weight_delta: Vector3, drift_speed: float = 0.05) -> void:
	regime_vector += weight_delta * drift_speed
	regime_vector.x = maxf(regime_vector.x, 0.0)
	regime_vector.y = maxf(regime_vector.y, 0.0)
	regime_vector.z = maxf(regime_vector.z, 0.0)
	var total: float = regime_vector.x + regime_vector.y + regime_vector.z
	if total > 0.0:
		regime_vector /= total
	evaluate_regime_drift()

func evaluate_regime_drift() -> void:
	var dominant_axis: int = 0
	var dominant_value: float = regime_vector.x
	if regime_vector.y > dominant_value:
		dominant_axis = 1
		dominant_value = regime_vector.y
	if regime_vector.z > dominant_value:
		dominant_axis = 2
		dominant_value = regime_vector.z

	var new_regime: RegimeType = RegimeType.values()[dominant_axis]
	if new_regime != current_regime_type:
		current_regime_type = new_regime
		regime_changed.emit(RegimeType.keys()[new_regime])

func get_state_capacity_modifier(key: String) -> float:
	var mods: Dictionary = STATE_CAPACITY_MODIFIERS.get(current_regime_type, {})
	return mods.get(key, 1.0)

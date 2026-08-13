class_name GlobalProject
extends Resource
## Represents a long-term instrument of indirect global power projection
## (Telecom Networks, Space Program, Debt Bailouts, Global Media Networks, etc.)

signal project_completed(project_id: String)
signal project_tick_processed(project_id: String, turns_remaining: int)

@export var project_id: String = ""
@export var project_name: String = ""
@export var capital_cost: float = 0.0
@export var turns_to_complete: int = 1
@export var target_region: String = ""
@export var global_tension_impact: float = 0.0
@export var influence_yield_per_turn: float = 0.0

var _turns_remaining: int = 0
var is_active: bool = false
var is_complete: bool = false

func start_project() -> bool:
	if GameState.player_treasury < capital_cost:
		return false
	GameState.modify_treasury(-capital_cost)
	_turns_remaining = turns_to_complete
	is_active = true
	is_complete = false
	return true

## Call once per game turn/era. Applies tension drag and yields influence to the target country.
func execute_project_tick(target_country: Country, faction_id: String = "Player") -> void:
	if not is_active or is_complete:
		return
	GameState.modify_tension(global_tension_impact / float(turns_to_complete))
	if target_country != null:
		target_country.add_influence(faction_id, influence_yield_per_turn)
	_turns_remaining -= 1
	project_tick_processed.emit(project_id, _turns_remaining)
	if _turns_remaining <= 0:
		complete_project()

func complete_project() -> void:
	is_active = false
	is_complete = true
	project_completed.emit(project_id)

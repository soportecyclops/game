class_name Country
extends Resource
## Represents a nation-state: its power stats, faction influence map, and population strata.

signal unrest_critical(country_name: String, unrest_level: float)
signal strata_radicalized(strata_key: String, radicalization: float)

@export var country_name: String = "Unnamed"
@export_range(0.0, 100.0) var stability: float = 50.0
@export_range(0.0, 100.0) var economic_power: float = 50.0
@export_range(0.0, 100.0) var sovereignty: float = 100.0

## faction_id (String) -> influence_points (float)
@export var influence_map: Dictionary = {}

## strata_key -> {"satisfaction": float, "radicalization": float, "population_share": float}
@export var population_strata: Dictionary = {
	"Elites": {"satisfaction": 60.0, "radicalization": 0.0, "population_share": 0.05},
	"MiddleClass": {"satisfaction": 55.0, "radicalization": 0.0, "population_share": 0.30},
	"Workers": {"satisfaction": 45.0, "radicalization": 0.0, "population_share": 0.55},
	"Military": {"satisfaction": 50.0, "radicalization": 0.0, "population_share": 0.10},
}

const UNREST_CRITICAL_THRESHOLD: float = 70.0

func add_influence(faction_id: String, amount: float) -> void:
	influence_map[faction_id] = influence_map.get(faction_id, 0.0) + amount

func adjust_strata_satisfaction(strata_key: String, delta: float) -> void:
	if not population_strata.has(strata_key):
		push_warning("Country.adjust_strata_satisfaction: unknown strata '%s'" % strata_key)
		return
	var entry: Dictionary = population_strata[strata_key]
	entry.satisfaction = clampf(entry.satisfaction + delta, 0.0, 100.0)
	# Low satisfaction pressures radicalization upward; recovery is slow.
	if entry.satisfaction < 40.0:
		entry.radicalization = clampf(entry.radicalization + (40.0 - entry.satisfaction) * 0.02, 0.0, 100.0)
	else:
		entry.radicalization = clampf(entry.radicalization - 0.5, 0.0, 100.0)
	population_strata[strata_key] = entry
	if entry.radicalization >= 70.0:
		strata_radicalized.emit(strata_key, entry.radicalization)

func calculate_unrest() -> float:
	var weighted_unrest: float = 0.0
	for strata_key: String in population_strata.keys():
		var entry: Dictionary = population_strata[strata_key]
		var strata_unrest: float = (100.0 - entry.satisfaction) * 0.5 + entry.radicalization * 0.5
		weighted_unrest += strata_unrest * float(entry.population_share)
	weighted_unrest *= (1.0 - (stability / 200.0))
	weighted_unrest = clampf(weighted_unrest, 0.0, 100.0)
	if weighted_unrest >= UNREST_CRITICAL_THRESHOLD:
		unrest_critical.emit(country_name, weighted_unrest)
	return weighted_unrest

## Returns the faction_id with the highest influence, or "" if no influence recorded.
func evaluate_influence_dominance() -> String:
	var dominant_faction: String = ""
	var dominant_value: float = -1.0
	for faction_id: String in influence_map.keys():
		var value: float = influence_map[faction_id]
		if value > dominant_value:
			dominant_value = value
			dominant_faction = faction_id
	return dominant_faction

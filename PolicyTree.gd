class_name PolicyTree
extends Node
## Holds all PolicyNode definitions and applies them against a target Country + GameState.
## Attach to a scene node, or instantiate directly: PolicyTree.new()

signal policy_applied(policy_id: String)
signal policy_failed(policy_id: String, reason: String)

var branches: Dictionary = {
	"Economy": {},   # id -> PolicyNode
	"Society": {},
	"Security": {},
}

var applied_policy_ids: Array[String] = []

## The Country this tree currently acts upon. Set externally before calling apply_policy().
var target_country: Country

func register_policy(node: PolicyNode) -> void:
	var branch_key: String = PolicyNode.Branch.keys()[node.branch].capitalize()
	if not branches.has(branch_key):
		branches[branch_key] = {}
	branches[branch_key][node.id] = node

func get_policy(policy_id: String) -> PolicyNode:
	for branch_dict: Dictionary in branches.values():
		if branch_dict.has(policy_id):
			return branch_dict[policy_id]
	return null

func _prerequisites_met(node: PolicyNode) -> bool:
	for prereq_id: String in node.prerequisites:
		if not applied_policy_ids.has(prereq_id):
			return false
	return true

func apply_policy(policy_id: String) -> bool:
	var node: PolicyNode = get_policy(policy_id)
	if node == null:
		policy_failed.emit(policy_id, "not_found")
		return false
	if applied_policy_ids.has(policy_id):
		policy_failed.emit(policy_id, "already_applied")
		return false
	if not _prerequisites_met(node):
		policy_failed.emit(policy_id, "prerequisites_not_met")
		return false
	if GameState.player_political_capital < node.cost:
		policy_failed.emit(policy_id, "insufficient_capital")
		return false
	if target_country == null:
		policy_failed.emit(policy_id, "no_target_country")
		return false

	GameState.modify_political_capital(-node.cost)
	_apply_effects(node.positive_effects)
	_apply_effects(node.unintended_consequences)
	GameState.drift_regime(node.regime_weight)

	applied_policy_ids.append(policy_id)
	policy_applied.emit(policy_id)
	return true

## Effects dict keys use dot-notation: "global_tension", "economic_power",
## "Workers.satisfaction", "treasury", "political_capital"
func _apply_effects(effects: Dictionary) -> void:
	for key: String in effects.keys():
		var value: float = effects[key]
		if key == "global_tension":
			GameState.modify_tension(value)
		elif key == "treasury":
			GameState.modify_treasury(value)
		elif key == "political_capital":
			GameState.modify_political_capital(value)
		elif key == "economic_power":
			target_country.economic_power = clampf(target_country.economic_power + value, 0.0, 100.0)
		elif key == "stability":
			target_country.stability = clampf(target_country.stability + value, 0.0, 100.0)
		elif key == "sovereignty":
			target_country.sovereignty = clampf(target_country.sovereignty + value, 0.0, 100.0)
		elif key.find(".") != -1:
			var parts: PackedStringArray = key.split(".")
			var strata_key: String = parts[0]
			var field: String = parts[1]
			if field == "satisfaction":
				target_country.adjust_strata_satisfaction(strata_key, value)

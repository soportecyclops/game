class_name PolicyNode
extends Resource
## A single policy inside a PolicyTree branch (Economy / Society / Security).

enum Branch { ECONOMY, SOCIETY, SECURITY }

@export var id: String = ""
@export var policy_name: String = ""
@export var branch: Branch = Branch.ECONOMY
@export var cost: float = 0.0
@export var prerequisites: Array[String] = []

## e.g. {"economic_power": 5.0, "Workers.satisfaction": 3.0}
@export var positive_effects: Dictionary = {}

## e.g. {"global_tension": 4.0, "Elites.satisfaction": -2.0}
@export var unintended_consequences: Dictionary = {}

## How this policy pulls the Regime Vector: x=Democracy, y=Autocracy, z=Totalitarianism
@export var regime_weight: Vector3 = Vector3.ZERO

var is_unlocked: bool = false

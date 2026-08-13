class_name GameController
extends Node
## Root gameplay orchestrator. Attach to a Node named "GameController"
## as a sibling (or parent) of MainUIController in the main scene.

@export var main_ui_path: NodePath
@export var policy_resources_folder: String = "res://data/policies/"

var main_ui: MainUIController
var policy_tree: PolicyTree
var player_country: Country
var active_projects: Dictionary = {} # project_id -> GlobalProject

func _ready() -> void:
	main_ui = get_node(main_ui_path) as MainUIController

	player_country = Country.new()
	player_country.country_name = "Player Nation"

	policy_tree = PolicyTree.new()
	add_child(policy_tree)
	policy_tree.target_country = player_country
	_load_all_policies(policy_resources_folder)

	main_ui.bind_country(player_country)

func _load_all_policies(folder_path: String) -> void:
	var dir: DirAccess = DirAccess.open(folder_path)
	if dir == null:
		push_warning("GameController: no policy folder found at %s" % folder_path)
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres"):
			var resource: Resource = load(folder_path.path_join(file_name))
			if resource is PolicyNode:
				policy_tree.register_policy(resource)
		file_name = dir.get_next()
	dir.list_dir_end()

func try_apply_policy(policy_id: String) -> bool:
	return policy_tree.apply_policy(policy_id)

func start_global_project(project: GlobalProject) -> bool:
	var started: bool = project.start_project()
	if started:
		active_projects[project.project_id] = project
	return started

## Call this from a "Next Turn" / "Advance Era" button.
func advance_turn(years: int = 1) -> void:
	for project_id: String in active_projects.keys():
		var project: GlobalProject = active_projects[project_id]
		project.execute_project_tick(player_country)
		if project.is_complete:
			active_projects.erase(project_id)
	GameState.advance_era(years)

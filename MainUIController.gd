class_name MainUIController
extends Control
## Attach to the root Control of the main dashboard scene.
## Expects child nodes matching the @onready paths below (see setup guide).

@onready var tension_bar: ProgressBar = %TensionBar
@onready var treasury_label: Label = %TreasuryLabel
@onready var capital_label: Label = %CapitalLabel
@onready var year_label: Label = %YearLabel
@onready var regime_label: Label = %RegimeLabel
@onready var unrest_bar: ProgressBar = %UnrestBar
@onready var alert_panel: PanelContainer = %AlertPanel
@onready var alert_label: Label = %AlertLabel

## Set externally (e.g. by GameController) to the Country currently under player management.
var active_country: Country

func _ready() -> void:
	GameState.tension_threshold_reached.connect(_on_tension_threshold_reached)
	GameState.regime_changed.connect(_on_regime_changed)
	GameState.era_advanced.connect(_on_era_advanced)
	GameState.treasury_changed.connect(_on_treasury_changed)
	GameState.political_capital_changed.connect(_on_capital_changed)

	alert_panel.visible = false
	_refresh_all()

func bind_country(country: Country) -> void:
	if active_country != null and active_country.unrest_critical.is_connected(_on_unrest_critical):
		active_country.unrest_critical.disconnect(_on_unrest_critical)
	active_country = country
	active_country.unrest_critical.connect(_on_unrest_critical)
	_refresh_unrest()

func _refresh_all() -> void:
	tension_bar.value = GameState.global_tension
	treasury_label.text = "Treasury: $%.0f" % GameState.player_treasury
	capital_label.text = "Political Capital: %.0f" % GameState.player_political_capital
	year_label.text = str(GameState.game_year)
	regime_label.text = GameStateManager.RegimeType.keys()[GameState.current_regime_type]
	_refresh_unrest()

func _refresh_unrest() -> void:
	if active_country == null:
		return
	unrest_bar.value = active_country.calculate_unrest()

func _on_tension_threshold_reached(new_level: float) -> void:
	tension_bar.value = GameState.global_tension
	_show_alert("Global tension reached %.0f%%" % new_level)

func _on_regime_changed(new_regime_type: String) -> void:
	regime_label.text = new_regime_type
	_show_alert("Regime shift: %s" % new_regime_type)

func _on_era_advanced(new_year: int) -> void:
	year_label.text = str(new_year)
	_refresh_unrest()

func _on_treasury_changed(new_value: float) -> void:
	treasury_label.text = "Treasury: $%.0f" % new_value

func _on_capital_changed(new_value: float) -> void:
	capital_label.text = "Political Capital: %.0f" % new_value

func _on_unrest_critical(country_name: String, unrest_level: float) -> void:
	unrest_bar.value = unrest_level
	_show_alert("%s unrest critical: %.0f%%" % [country_name, unrest_level])

func _show_alert(message: String) -> void:
	alert_label.text = message
	alert_panel.visible = true
	var timer: SceneTreeTimer = get_tree().create_timer(4.0)
	timer.timeout.connect(func() -> void: alert_panel.visible = false)

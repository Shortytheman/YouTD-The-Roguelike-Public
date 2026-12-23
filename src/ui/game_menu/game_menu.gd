extends VBoxContainer


enum Tab {
	MAIN = 0,
	ENCYCLOPEDIA,
	SETTINGS,
}


signal continue_pressed()
signal restart_pressed()
signal quit_pressed()


@export var _tab_container: TabContainer
@export var _settings_menu: SettingsMenu
@export var _encyclopedia_placeholder: PanelContainer
@export var _restart_button: Button

var _encyclopedia_instance: EncyclopediaMenu = null
@onready var _quit_button: Button = $TabContainer/MainTab/VBoxContainer/QuitButton
var _save_button: Button
const SAVE_TEXT: String = "Save run"


# Over everything in the HUD, also its tooltips
const Z_INDEX: int = ButtonTooltip.Z_INDEX + 10


func _ready():
	z_index = Z_INDEX
	UiFade.add_to(self)
	_settings_menu.set_opened_in_game(true)

#	NOTE: a multiplayer run can't be restarted by one player
	_restart_button.visible = Globals.get_player_mode() == PlayerMode.enm.SINGLEPLAYER

#	Save run, under Continue. Single player only, see SavedRun.
	_save_button = Button.new()
	_save_button.text = SAVE_TEXT
	_save_button.focus_mode = Control.FOCUS_NONE
	_save_button.tooltip_text = "Save this run and continue it later from the main menu.\nThe run continues at the first wave that isn't finished, so a wave in progress starts again."
	_save_button.visible = SavedRun.can_save()
	_save_button.pressed.connect(_on_save_button_pressed)
	_restart_button.get_parent().add_child(_save_button)
	_restart_button.get_parent().move_child(_save_button, _restart_button.get_index())


func _on_continue_button_pressed():
	continue_pressed.emit()


func _on_settings_button_pressed():
	_tab_container.current_tab = Tab.SETTINGS


func _on_hidden():
	_tab_container.current_tab = Tab.MAIN


func _on_settings_menu_cancel_pressed():
	_tab_container.current_tab = Tab.MAIN


func _on_settings_menu_ok_pressed():
	_tab_container.current_tab = Tab.MAIN


func _on_save_button_pressed():
	_save_run()


# Returns true if the run was saved
func _save_run() -> bool:
	var local_player: Player = PlayerManager.get_local_player()
	if local_player == null || local_player.get_team().finished_the_game():
		return false

#	NOTE: the button keeps its text, the message says it's done
	var next_wave: int = SavedRun.save(local_player)
	if next_wave < 0:
		Messages.add_error(local_player, "Saving the run failed.")

		return false

	Messages.add_normal(local_player, "[color=GOLD]Run saved.[/color] Continue it from the main menu, at wave %d." % next_wave)

	return true


# Both end the run, so they ask for a second click
func _on_restart_button_pressed():
	ConfirmPopup.ask(self, "Restart the run? This run ends.", func(): restart_pressed.emit())


func _on_quit_button_pressed():
	var local_player: Player = PlayerManager.get_local_player()
	var can_save: bool = SavedRun.can_save() && local_player != null && !local_player.get_team().finished_the_game()
	if !can_save:
		ConfirmPopup.ask(self, "Quit to the main menu?", func(): quit_pressed.emit())

		return

	var popup: ConfirmPopup = ConfirmPopup.ask(self, "Quit to the main menu?\nA saved run can be continued later.", _save_and_quit, "Save & quit", "Cancel")
	popup.add_choice("Quit without saving", func(): quit_pressed.emit())


# NOTE: stays in the run if saving failed, _save_run() says so
func _save_and_quit():
	if _save_run():
		quit_pressed.emit()


# NOTE: the encyclopedia is made on the first visit and kept, so
# the next visits are instant and stay where the player was
func _on_encyclopedia_button_pressed() -> void:
	_tab_container.current_tab = Tab.ENCYCLOPEDIA
	
	if _encyclopedia_instance == null:
		var encyclopedia_scene: PackedScene = load("res://src/ui/title_screen/encyclopedia_menu.tscn")
		_encyclopedia_instance = encyclopedia_scene.instantiate()
		_encyclopedia_placeholder.add_child(_encyclopedia_instance)
		_encyclopedia_instance.close_pressed.connect(_on_encyclopedia_menu_close_pressed)


func _on_encyclopedia_menu_close_pressed() -> void:
	_tab_container.current_tab = Tab.MAIN

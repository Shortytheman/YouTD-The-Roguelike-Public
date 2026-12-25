class_name WorkersMenu extends PanelContainer


# Shows all workers (builders). They are unlocked in a fixed
# order by winning runs. The Select button picks the worker being
# looked at for the next run. See WorkerBrowser.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()

var _browser: WorkerBrowser
var _select_button: Button


#########################
###     Built-in      ###
#########################

func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Workers", MenuFrame.SIZE_L)
	_browser = WorkerBrowser.new()
	frame.body.add_child(_browser)
	frame.add_back(func(): close_pressed.emit())
	_select_button = frame.add_main("Select", _browser.select_inspected)

	_browser.inspected.connect(_on_inspected)
	_browser.chosen.connect(_browser.select_inspected)
	_on_inspected(_browser.get_inspected())
	visibility_changed.connect(_on_visibility_changed)


#########################
###     Callbacks     ###
#########################

func _on_inspected(_builder_id: int):
	_select_button.disabled = !_browser.can_select_inspected()
	_select_button.text = _browser.get_select_text()


func _on_visibility_changed():
	if visible:
		_browser.inspect(Progression.get_selected_builder())

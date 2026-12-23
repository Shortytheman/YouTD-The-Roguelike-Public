extends Builder


const BOON_REROLLS: int = 3


func _init():
	_merchant_skips = true


func apply_to_player(player: Player):
	player.get_roguelike().add_boon_rerolls(BOON_REROLLS)

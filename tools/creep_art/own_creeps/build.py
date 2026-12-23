# Makes the game's own creeps from nothing: runs Blender for each
# one and draws the previews. Normal Python (needs Pillow):
#   python build.py [creep ...] [--low]
#
# Creeps: mass normal champion air boss challenge_mass
# challenge_boss (all when none are given). --stills only redoes
# the large pictures, --death only the sheets' death row,
# --same-size draws a sheet again in the size it had. --low is a quick look
# (256 px cells, few samples) into own_prototypes/low.
#
# Into art/creeps/own_prototypes/:
#   sheets/<creep>.png + .json   for art/creeps/sheets/, then run
#                                import_creeps.gd as usual
#   blend/<creep>.blend          the rigged model with Walk and Death
#   <creep>_still.png            large picture
#   air_icon.png                 the flyer for its icon, transparent
#   <creep>_walk.gif, _death.gif, _contact.png   at in-game size
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "../../../art/creeps/own_prototypes"))
BLENDER = os.environ.get("BLENDER", "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe")
ALL = ["mass", "normal", "champion", "air", "boss", "challenge_mass", "challenge_boss"]


# The most telling moment of the walk for the large picture
STILL_FRAME = {"champion": "12", "normal": "11", "air": "3", "challenge_boss": "12", "challenge_mass": "9"}


def blender(script, *args):
	done = subprocess.run([BLENDER, "--background", "--factory-startup", "--python-exit-code", "1", "--python", os.path.join(HERE, script), "--", *args], stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace")
	for line in done.stdout.splitlines() + done.stderr.splitlines():
		if line.startswith(("PART walk", "INFO", "ERROR", "Traceback")) or "Error:" in line:
			print("  " + line)
	if done.returncode != 0:
		sys.exit("%s failed:\n%s" % (script, (done.stdout + done.stderr)[-3000:]))


low = "--low" in sys.argv
only_stills = "--stills" in sys.argv
death = ["keep=1"] if "--death" in sys.argv else ["keep=size"] if "--same-size" in sys.argv else []
names = [a for a in sys.argv[1:] if not a.startswith("--")] or ALL
folder = os.path.join(OUT, "low") if low else OUT
sheets = folder if low else os.path.join(OUT, "sheets")
blends = folder if low else os.path.join(OUT, "blend")
for path in (folder, sheets, blends):
	os.makedirs(path, exist_ok=True)
for name in names:
	print(name, flush=True)
	blend = os.path.join(blends, name + ".blend")
	sheet = os.path.join(sheets, name + ".png")
	if not only_stills:
		blender(name + ".py", blend, "1.4" if low else "1.0")
		blender("stage.py", blend, "sheet", sheet, "size=256" if low else "size=512", "samples=12" if low else "samples=48", *death)
	if not low:
		blender("stage.py", blend, "still", os.path.join(OUT, name + "_still.png"), "size=1024", "samples=96", "action=Walk", "frame=" + STILL_FRAME.get(name, "5"), "ground=1", "fill=0.8")
	if name == "air" and not low:
#		The other icons are cut from the first walk frame, which
#		doesn't suit the wings
		blender("stage.py", blend, "still", os.path.join(OUT, "air_icon.png"), "size=512", "samples=96", "action=Walk", "frame=1", "yaw=65", "elev=12", "fill=0.95", "outline=1")
	subprocess.run([sys.executable, os.path.join(HERE, "preview.py"), sheet, folder, name], check=True)

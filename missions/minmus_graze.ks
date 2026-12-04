// minmus_graze - free-return flyby of Minmus: one burn out, swing round
// Minmus with science running, fall back to Kerbin and land. Port of the old
// mingraze.ks.
// The transfer burn is tuned so Minmus's gravity sends the craft home with
// a 30 km periapsis; return_home only makes a small correction if needed.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "match_plane", "target", Minmus),
  lex("step", "hohmann", "target", Minmus, "freeReturn", 30000, "minPe", 3000),
  lex("step", "warp", "to", "soi", "label", "Coast to Minmus"),
  lex("step", "science", "label", "Science on the way in"),
  lex("step", "warp", "to", "pe", "lead", 120, "label", "Warp to closest approach"),
  lex("step", "science", "label", "Science at closest approach"),
  lex("step", "return_home", "pe", 30000),
  lex("step", "chutes")
).

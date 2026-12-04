// mun_graze - free-return flyby of the Mun: one burn out, swing round the
// Mun with science running, fall back to Kerbin and land. Port of the old
// mun_graze.ks / grazeHome.ks.
// The transfer burn is tuned so the Mun's gravity sends the craft home with
// a 30 km periapsis; return_home only makes a small correction if needed.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "hohmann", "target", Mun, "freeReturn", 30000, "minPe", 5000),
  lex("step", "warp", "to", "soi", "label", "Coast to the Mun"),
  lex("step", "science", "label", "Science on the way in"),
  lex("step", "warp", "to", "pe", "lead", 120, "label", "Warp to closest approach"),
  lex("step", "science", "label", "Science at closest approach"),
  lex("step", "return_home", "pe", 30000),
  lex("step", "chutes")
).

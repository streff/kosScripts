// comsat_mun - mission for each Mun relay sat's own kOS part.
@lazyglobal off.

global MISSION is list(
  lex("step", "wait_separated"),
  lex("step", "take_control"),
  lex("step", "ignite"),
  lex("step", "deploy", "dishTarget", "Kerbin"),
  lex("step", "circularise", "at", "ap"),
  lex("step", "set_period", "alt", 500000),
  lex("step", "hand_back")
).

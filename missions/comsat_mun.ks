// comsat_mun - mission for each Mun relay sat's own kOS part.
@lazyglobal off.

global MISSION is list(
  lex("step", "wait_separated", "carrier", "comsat_carrier_mun"),
  lex("step", "deploy", "dishTarget", "Kerbin"),
  lex("step", "circularise", "at", "ap"),
  lex("step", "set_period", "alt", 500000)
).

// comsat_kerbin - mission for each Kerbin relay sat's own kOS part.
// Rides up on comsat_carrier_kerbin, then after release: antennas out, dish
// aimed at the Mun, circularise at apoapsis, match the ring period.
@lazyglobal off.

global MISSION is list(
  lex("step", "wait_separated"),
  lex("step", "take_control"),
  lex("step", "ignite"),
  lex("step", "deploy", "dishTarget", "Mun"),
  lex("step", "circularise", "at", "ap"),
  lex("step", "set_period", "alt", 1000000),
  lex("step", "hand_back")
).

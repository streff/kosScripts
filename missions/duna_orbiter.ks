// duna_orbiter - probe to a low orbit around Duna.
// First interplanetary mission: proves the window, ejection, course
// correction and capture steps before landers or Jool.
//
// Before launch:
//  - Delta-v: about 3,400 to orbit, ~1,050 ejection, up to ~100 for
//    corrections, ~650 to capture into a 100 km Duna orbit (about 5,200 m/s
//    total, more with FAR losses - check with Kerbal Engineer).
//  - Power: the window can be up to ~2 game years away and the flight about
//    250 days. Kerbalism keeps using power, so give it solar panels plus
//    batteries for shadow passes.
//  - Comms: give it a dish that reaches Kerbin from Duna (e.g. Communotron
//    88-88, or the KR-7 at shorter ranges). kOS flies the mission on its own,
//    so a link is only needed for your logs and science.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy", "dishTarget", "Kerbin"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "transfer_planet", "target", Duna, "pe", 100000),
  lex("step", "course_correct", "target", Duna, "pe", 100000, "label", "First course correction"),
  lex("step", "course_correct", "target", Duna, "pe", 100000, "daysBefore", 20,
      "label", "Final trim, 20 days out"),
  lex("step", "capture", "body", Duna, "pe", 100000),
  lex("step", "science")
).

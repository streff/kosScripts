// comsat_carrier_mun - carrier that puts 4 relay sats in a 500 km
// equatorial ring around the Mun. Same build rules as the Kerbin carrier:
// carrier kOS tag "comsat_carrier_mun", sat kOS tags "comsat_mun",
// decouplers tagged sat1 .. sat4 with staging disabled.
// Sats: kOS part, small engine, reaction wheel, battery, solar panels,
// Communotron 16 and an HG-5 dish (aimed at Kerbin).
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000, "minStage", 0),
  lex("step", "deploy"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "hohmann", "target", Mun, "pe", 500000),
  lex("step", "capture", "body", Mun, "pe", 500000),
  lex("step", "set_inclination", "inc", 0, "label", "Equatorial at the Mun"),
  lex("step", "resonant_orbit", "alt", 500000, "ratio", 0.75),
  lex("step", "release", "tag", "sat1"),
  lex("step", "release", "tag", "sat2"),
  lex("step", "release", "tag", "sat3"),
  lex("step", "release", "tag", "sat4")
).

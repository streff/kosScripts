// comsat_carrier_kerbin - carrier that puts 4 relay sats in a 1,000 km ring.
// Set the carrier's kOS part tag to "comsat_carrier_kerbin" and each sat's
// kOS part tag to "comsat_kerbin" (all four use the same mission).
//
// VAB checklist:
//  - Tag the decoupler (or docking port) holding each sat: sat1 .. sat4.
//  - Right-click each sat decoupler and choose "Disable Staging", so
//    auto-staging can never fire them, and set minStage below to the
//    carrier's last stage.
//  - Each sat: kOS part, small engine (Ant/Spark, thrust limiter well down),
//    reaction wheel, battery (it has to ride out Kerbin's shadow), solar
//    panels, Communotron 16 and a Comms DTS-M1 dish.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000, "minStage", 0),
  lex("step", "deploy"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "resonant_orbit", "alt", 1000000, "ratio", 0.75),
  lex("step", "release", "tag", "sat1"),
  lex("step", "release", "tag", "sat2"),
  lex("step", "release", "tag", "sat3"),
  lex("step", "release", "tag", "sat4")
).

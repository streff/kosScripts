// ariane_comsat_mun - your Ariane 5-style carrier: 4 relay sats into a 500 km equatorial ring around the Mun.
// kOS tags: carrier kOS part "ariane_comsat_mun", each sat's kOS part "comsat_mun".
// Give every kOS part the streff_boot.ks boot file.
//
// Staging (as built): 5 = solids + core, 4 = drop solids, 3 = upper stage
// engine; 2, 1 = no thrust; 0 = the sat decouplers. minStage 3 on every
// step means auto-staging stops once the upper stage is lit, so stages 2-0
// are never fired by the script.
// Fairing: jettisoned by its own deploy button at 85% of the atmosphere
// height (works for stock and Simple Adjustable Fairings). If yours only
// goes by staging, stage it by hand above ~60 km.
//
// Deploy: the carrier's solar panels are left alone and only antennas
// tagged "carrier_comms" are activated, so nothing inside the bays deploys.
// Each sat extends its own panels and antennas after release.
//
// Release, for each sat n: open the bays (first time), swing hinge n to
// 75 deg, decouple sat n, then hold 5 minutes while the sat circularises.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000, "minStage", 3),
  lex("step", "deploy", "panels", false, "tag", "carrier_comms"),
  lex("step", "set_inclination", "inc", 0, "minStage", 3),
  lex("step", "hohmann", "target", Mun, "pe", 500000, "minStage", 3),
  lex("step", "capture", "body", Mun, "pe", 500000, "minStage", 3),
  lex("step", "set_inclination", "inc", 0, "minStage", 3, "label", "Equatorial at the Mun"),
  lex("step", "resonant_orbit", "alt", 500000, "ratio", 0.75, "minStage", 3),
  lex("step", "release", "tag", "sat1", "hinge", "hinge1", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat2", "hinge", "hinge2", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat3", "hinge", "hinge3", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat4", "hinge", "hinge4", "bays", true, "before", 150)
).

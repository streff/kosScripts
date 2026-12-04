// ariane_comsat_mun - your Ariane 5-style carrier: 4 relay sats into a 500 km equatorial ring around the Mun.
// kOS tags: carrier kOS part "ariane_comsat_mun", each sat's kOS part "comsat_mun".
// Give every kOS part the streff_boot.ks boot file.
//
// Staging (as built): 4 = solids + core, 3 = drop solids, 2 = Poodle upper
// stage, 1 = fairing, 0 = the sat decouplers. Sats ride in a Mk3 CRG-50
// cargo bay, each on a hinge.
// minStage 2 on every step: auto-staging stops once the Poodle is lit.
// The launch step fires stage 1 once, deliberately, above ~60 km and only
// while the Poodle (stage 2) is running ("fairingStage", 1). Stage 0 is
// never fired: each sat switches its own engine on after release
// ("ignite" in its mission).
//
// Deploy: the carrier's solar panels are left alone and only antennas
// tagged "carrier_comms" are activated, so nothing inside the bays deploys.
// Each sat extends its own panels and antennas after release.
//
// Release, for each sat n: open the cargo bay (first time), swing hinge n to
// 75 deg, decouple sat n, then hold 5 minutes while the sat circularises.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000, "minStage", 2, "fairingStage", 1),
  lex("step", "deploy", "panels", false, "tag", "carrier_comms"),
  lex("step", "set_inclination", "inc", 0, "minStage", 2),
  lex("step", "hohmann", "target", Mun, "pe", 500000, "minStage", 2),
  lex("step", "capture", "body", Mun, "pe", 500000, "minStage", 2),
  lex("step", "set_inclination", "inc", 0, "minStage", 2, "label", "Equatorial at the Mun"),
  lex("step", "resonant_orbit", "alt", 500000, "ratio", 0.75, "minStage", 2),
  lex("step", "release", "tag", "sat1", "hinge", "hinge1", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat2", "hinge", "hinge2", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat3", "hinge", "hinge3", "bays", true, "before", 150),
  lex("step", "release", "tag", "sat4", "hinge", "hinge4", "bays", true, "before", 150)
).

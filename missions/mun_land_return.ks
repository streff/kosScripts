// mun_land_return - land on the Mun, do science, fly home.
//
// Check before flying:
//  - minStage = the stage your lander's engine is in (1 on the current
//    design), so nothing at the Mun or on the way home stages it away.
//  - Re-entry separation: tag the decoupler under the capsule/heat shield
//    "reentry" in the VAB (Change Part Name). The chutes step decouples it
//    10 km above the atmosphere. No tag = no separation.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "hohmann", "target", Mun, "pe", 30000),
  lex("step", "capture", "body", Mun, "pe", 30000),
  lex("step", "set_inclination", "inc", 0, "label", "Equatorial at the Mun"),
  lex("step", "land", "minStage", 1, "log", true),
  lex("step", "science"),
  lex("step", "wait_for", "lights", true,
      "message", "EVA / plant a flag, then toggle the lights to leave"),
  lex("step", "launch", "alt", 20000, "minStage", 1, "label", "Mun take-off"),
  lex("step", "return_home", "pe", 30000, "minStage", 1),
  lex("step", "chutes")
).

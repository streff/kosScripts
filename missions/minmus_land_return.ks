// minmus_land_return - land on Minmus, do science, fly home.
// Port of the old minreturn.ks. Same rules as mun_land_return:
//  - minStage = your lander engine's stage on land / take-off / return
//  - tag the decoupler under the capsule "reentry" to drop the rest before
//    re-entry
// Minmus has weak gravity (0.49 m/s^2), so landings are gentle and the
// take-off orbit can be low.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "match_plane", "target", Minmus),
  lex("step", "hohmann", "target", Minmus, "pe", 20000),
  lex("step", "capture", "body", Minmus, "pe", 20000),
  lex("step", "set_inclination", "inc", 0, "label", "Equatorial at Minmus"),
  lex("step", "land", "minStage", 1, "log", true),
  lex("step", "science"),
  lex("step", "wait_for", "lights", true,
      "message", "EVA / plant a flag, then toggle the lights to leave"),
  lex("step", "launch", "alt", 15000, "minStage", 1, "label", "Minmus take-off"),
  lex("step", "return_home", "pe", 30000, "minStage", 1),
  lex("step", "chutes")
).

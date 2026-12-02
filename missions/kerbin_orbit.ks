// kerbin_orbit - tourist hop: orbit, science, wait for EVA, come home.
// Port of the old kOrbit.ks. Set the kOS part's name tag to "kerbin_orbit".
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 80000),
  lex("step", "deploy"),
  lex("step", "science"),
  lex("step", "wait_for", "lights", true,
      "message", "Do your EVA, then toggle the lights to come home"),
  lex("step", "set_apsis", "which", "pe", "alt", 30000, "label", "Deorbit burn"),
  lex("step", "chutes", "stageFirst", true)
).

// mun_survey - polar orbit around the Mun.
// Port of the old munSurvey.ks. The SCANsat steps are left out because
// SCANsat isn't in your current install.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy", "dishTarget", "Mission Control"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "hohmann", "target", Mun, "pe", 100000),
  lex("step", "capture", "body", Mun, "pe", 100000),
  lex("step", "set_inclination", "inc", 90, "label", "Go polar"),
  lex("step", "science")
).

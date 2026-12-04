// minmus_survey - polar orbit around Minmus with science.
// Port of the old minSurvey.ks (SCANsat steps left out).
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "match_plane", "target", Minmus),
  lex("step", "hohmann", "target", Minmus, "pe", 30000),
  lex("step", "capture", "body", Minmus, "pe", 30000),
  lex("step", "set_inclination", "inc", 90, "label", "Go polar"),
  lex("step", "science")
).

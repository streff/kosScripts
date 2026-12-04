// launch_test - just launch to orbit, with the detailed launch log.
// For trying out new rockets. Change minStage if the craft has stages you
// don't want auto-staged (payload decouplers etc.).
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 80000, "log", true)
).

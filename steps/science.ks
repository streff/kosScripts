// science - start (or stop) experiments: Kerbalism and stock.
// Options: mode = "start" or "stop" ("start")
//          filter = only experiments whose name contains this, e.g. "gravity" ("")
// Kerbalism experiments run over time and transmit on their own, so start
// them and let the mission carry on; add a "stop" step later if you need the
// power back.
@lazyglobal off.
parameter p is lex().

local mode is opt(p, "mode", "start").
say("Science: " + run_science(mode, opt(p, "filter", "")) + " experiments " + mode + "ed").
wait 2.

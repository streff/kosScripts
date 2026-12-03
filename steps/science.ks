// science - start (or stop) experiments: Kerbalism and stock.
// Options: mode = "start" or "stop" ("start")
//          filter = only experiments whose name contains this, e.g. "gravity" ("")
// Kerbalism experiments run over time and transmit on their own, so start
// them and let the mission carry on; add a "stop" step later if you need the
// power back.
@lazyglobal off.
parameter p is lex().

local mode is opt(p, "mode", "start").
local done is run_science(mode, opt(p, "filter", "")).
if mode = "stop" { say("Science: " + done + " experiments stopped"). }
else { say("Science: " + done + " experiments started"). }
wait 2.

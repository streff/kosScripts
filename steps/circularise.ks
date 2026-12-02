// circularise - circularise at apoapsis or periapsis.
// Options: at = "ap" or "pe" ("ap"), minStage (0)
// Replaces circ_ap.ks.
@lazyglobal off.
parameter p is lex().

node_circularise(opt(p, "at", "ap")).
exec_node(true, 0.1, opt(p, "minStage", 0)).
say("Orbit: " + round(ship:apoapsis) + " x " + round(ship:periapsis)).

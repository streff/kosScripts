// set_apsis - change the periapsis or apoapsis by burning at the other one.
// Options: which = "pe" or "ap" (required), alt in m (required), minStage (0)
// e.g. deorbit from Kerbin: lex("step", "set_apsis", "which", "pe", "alt", 30000)
@lazyglobal off.
parameter p.

node_set_apsis(p["which"], p["alt"]).
exec_node(true, 0.1, opt(p, "minStage", 0)).
say("Orbit: " + round(ship:apoapsis) + " x " + round(ship:periapsis)).

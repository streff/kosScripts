// hohmann - transfer burn to a moon or planet sharing your parent body.
// Options: target = a body, e.g. Mun (required), minStage (0)
// Replaces streff_hohmann.ks. Assumes a roughly circular orbit in about the
// target's plane (run set_inclination first if needed).
@lazyglobal off.
parameter p.

local tgt is p["target"].
local nd is node_hohmann(tgt).
if tgt:istype("Body") and not has_encounter(nd, tgt) {
  say("Warning: no encounter with " + tgt:name + " found - burning anyway").
}
exec_node(true, 0.1, opt(p, "minStage", 0)).
if ship:orbit:hasnextpatch {
  say("Encounter: " + ship:orbit:nextpatch:body:name + ", Pe " + round(ship:orbit:nextpatch:periapsis)).
}

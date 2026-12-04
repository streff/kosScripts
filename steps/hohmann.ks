// hohmann - transfer burn to a moon or planet sharing your parent body.
// Options: target = a body, e.g. Mun (required), minStage (0)
//          pe = periapsis to aim for at the target, m (30000). The burn is
//          fine-tuned before leaving, so it doesn't arrive on a crash course.
//          freeReturn = home periapsis in m (e.g. 30000): instead of aiming
//                 for "pe", tune the burn so that after swinging past the
//                 target the craft falls back home with this periapsis - a
//                 free-return flyby (the old "graze" missions). No burn is
//                 needed at the target; return_home tidies up afterwards.
//          minPe = with freeReturn, lowest acceptable pass over the target, m
//                 (5000)
// Replaces streff_hohmann.ks. Assumes a roughly circular orbit in about the
// target's plane (run set_inclination first if needed).
@lazyglobal off.
parameter p.

local tgt is p["target"].
local nd is node_hohmann(tgt).
if tgt:istype("Body") {
  if has_encounter(nd, tgt) {
    local plannedPe is refine_periapsis(nd, tgt, opt(p, "pe", 30000)).
    if p:haskey("freeReturn") {
      local homeBody is ship:body.
      local wantHome is p["freeReturn"].
      local minPe is opt(p, "minPe", 5000).
      local function miss {
        if not has_encounter(nd, tgt) { return 1e12. }
        local flyby is nd:orbit:nextpatch.
        local penalty is 20 * max(0, minPe - flyby:periapsis).
        if not (flyby:hasnextpatch and flyby:nextpatch:body = homeBody) { return 1e11 + penalty. }
        return abs(flyby:nextpatch:periapsis - wantHome) + penalty.
      }
      local missLeft is refine_node(nd, miss@, 2000, list(2, 0.5, 0.1, 0.02), 80).
      if has_encounter(nd, tgt) and nd:orbit:nextpatch:hasnextpatch {
        set plannedPe to nd:orbit:nextpatch:periapsis.
        say("Free return: pass " + tgt:name + " at " + round(plannedPe) + " m, back home at Pe "
          + round(nd:orbit:nextpatch:nextpatch:periapsis)).
      } else {
        say("Couldn't find a free return (miss " + round(missLeft) + ") - return_home will burn instead").
      }
    }
    say("Planned " + tgt:name + " Pe: " + round(plannedPe) + " (node " + round(nd:deltav:mag, 1) + " m/s)").
  } else {
    say("Warning: no encounter with " + tgt:name + " found - burning anyway").
  }
}
exec_node(true, 0.1, opt(p, "minStage", 0)).
if ship:orbit:hasnextpatch {
  say("Encounter: " + ship:orbit:nextpatch:body:name + ", Pe " + round(ship:orbit:nextpatch:periapsis)).
}

// return_home - from orbit around a moon (Mun, Minmus) back to its parent
// (Kerbin), arriving with a periapsis inside the atmosphere for re-entry.
// Replaces grazeHome.ks and gohome.ks.
// Options: pe = periapsis at homeBody, m (30000 - good for Kerbin re-entry)
//          minStage (0)
// Ends just above the atmosphere; follow it with the chutes step.
@lazyglobal off.
parameter p is lex().

local function main {
  local tgtPe is opt(p, "pe", 30000).
  local minStage is opt(p, "minStage", 0).
  // Home is the planet: the body we're orbiting if that's a planet (its
  // parent is the Sun), otherwise our moon's parent. Working it out this way
  // means a reboot part-way home (already in Kerbin's SOI) carries on to
  // Kerbin instead of treating Kerbin as the moon to escape from.
  local homeBody is ship:body.
  if ship:body:hasbody and ship:body:body <> Sun { set homeBody to ship:body:body. }
  if p:haskey("home") { set homeBody to p["home"]. }
  if ship:body = homeBody { say("Already in " + homeBody:name + " SOI - continuing home"). }

  if ship:status = "LANDED" or ship:status = "SPLASHED" {
    say("return_home: launch into orbit first").
    return.
  }

  // 1. Escape the moon, aimed at the right periapsis at homeBody.
  if ship:body <> homeBody and ship:body:body = homeBody {
    if not (ship:orbit:hasnextpatch and ship:orbit:nextpatch:body = homeBody) {
      local nd is node_return(tgtPe).
      if nd:istype("Boolean") {
        say("return_home: couldn't find an escape burn").
        return.
      }
      say("Escape burn " + round(nd:deltav:mag) + " m/s, planned "
        + homeBody:name + " Pe " + round(nd:orbit:nextpatch:periapsis)).
      exec_node(true, 0.1, minStage).
    }
    say("Coasting to " + homeBody:name + " SOI").
    warp_to_soi().
    wait until ship:body = homeBody.
  }

  // 2. Correct the periapsis if it's drifted (cheap this far out).
  if abs(ship:periapsis - tgtPe) > max(tgtPe * 0.1, 5000) {
    say("Correcting Pe from " + round(ship:periapsis)).
    local nd is add_node(time:seconds + 300, 0, 0, 0).
    local function miss {
      return abs(nd:orbit:periapsis - tgtPe).
    }
    refine_node(nd, miss@, max(tgtPe * 0.02, 1000), list(5, 1, 0.2, 0.05)).
    exec_node(true, 0.1, minStage).
  }
  say(homeBody:name + " Pe: " + round(ship:periapsis)).

  // 3. Warp until just above the atmosphere.
  if body:atm:exists {
    local tA is time_to_altitude(body:atm:height * 1.3).
    if tA > 60 {
      say("Warping to the edge of the atmosphere (" + round(tA / 60) + " min)").
      warp_to_time(time:seconds + tA, 10).
    }
  }
  say("Ready for re-entry").
}
main().

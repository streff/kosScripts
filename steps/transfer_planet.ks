// transfer_planet - leave the home planet for another planet (Duna, Jool...).
// Start in a low, roughly equatorial parking orbit (e.g. 100 km at Kerbin).
//  1. Works out the next Hohmann window from the planets' positions and
//     warps to it (this can be up to ~2 game years - make sure the craft
//     has power: Kerbalism keeps using it).
//  2. Plans the ejection burn, tuned on how close it brings the craft to the
//     target, then on the periapsis there, and flies it.
//  3. Warps out of the home planet's SOI into solar orbit.
// Follow with course_correct, then capture.
// Options: target = a planet, e.g. Duna (required)
//          pe = periapsis to aim for at the target, m (atmosphere + 50 km)
//          window = false to skip waiting for the window (true)
//          minStage (0)
// Safe to resume: if the craft is already in solar orbit it skips to the end.
@lazyglobal off.
parameter p.

local function main {
  local tgt is p["target"].
  local tgtPe is opt(p, "pe", tgt:atm:height + 50000).
  local minStage is opt(p, "minStage", 0).
  if ship:body = tgt { say("Already at " + tgt:name). return. }
  if ship:body = tgt:body {
    say("Already in solar orbit - skipping the ejection").
    return.
  }
  local w is next_window(ship:body, tgt).
  local daysAway is (w["ut"] - time:seconds) / 21600.
  say("Next " + tgt:name + " window in " + round(daysAway, 1) + " days, flight "
    + round(w["transfer"] / 21600) + " days").
  if opt(p, "window", true) and w["ut"] - time:seconds > ship:orbit:period * 2 {
    say("Warping to the window").
    warp_to_time(w["ut"] - ship:orbit:period).
  }
  say("Planning the ejection burn (this takes a minute or two)").
  // Planning runs thousands of predictions: let kOS work faster meanwhile.
  local oldIpu is config:ipu.
  set config:ipu to 2000.
  local nd is node_ejection(tgt, tgtPe, w["ut"], w["transfer"]).
  set config:ipu to oldIpu.
  if nd:istype("Boolean") {
    say("transfer_planet: couldn't plan an ejection").
    return.
  }
  local miss is transfer_miss(nd, tgt, tgtPe, nd:time + w["transfer"] * 0.6, nd:time + w["transfer"] * 1.4).
  if miss < 1e9 {
    say("Ejection " + round(nd:deltav:mag) + " m/s: encounter, Pe off target by " + round(miss / 1000) + " km").
  } else {
    say("Ejection " + round(nd:deltav:mag) + " m/s: closest approach " + round((miss - 1e9) / 1000) + " km - course_correct will fix it").
  }
  exec_node(true, 0.1, minStage).
  say("Leaving " + ship:body:name).
  warp_to_soi().
  say("In solar orbit").
}
main().

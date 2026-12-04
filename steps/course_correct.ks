// course_correct - small burn on the way to a planet so the craft arrives
// with the right periapsis (or gets an encounter at all).
// Options: target = the planet (required)
//          pe = periapsis to aim for, m (atmosphere + 50 km)
//          tol = good enough if the periapsis is within this, m (10% of pe)
//          after = burn this long from now, s (1 game day = 21600)
//          daysBefore = instead, burn this many game days before arrival
//                       (e.g. 20 for a final trim closer in)
//          minStage (0)
// Run it once after transfer_planet; running it again later (closer in)
// refines further and is cheap.
@lazyglobal off.
parameter p.

local function main {
  local tgt is p["target"].
  local tgtPe is opt(p, "pe", tgt:atm:height + 50000).
  local tol is opt(p, "tol", tgtPe * 0.1).
  if ship:body = tgt { say("Already at " + tgt:name). return. }
  // How far off are we now? Use the craft's own orbit patches.
  local o is ship:orbit.
  local found is false.
  from { local i is 0. } until i >= 3 or found or not o:hasnextpatch step { set i to i + 1. } do {
    set o to o:nextpatch.
    if o:body = tgt { set found to true. }
  }
  if found and abs(o:periapsis - tgtPe) <= tol {
    say("On course: " + tgt:name + " Pe " + round(o:periapsis / 1000) + " km - no correction needed").
    return.
  }
  // Search out to well past the expected arrival.
  local t1 is time:seconds + ship:orbit:period * 0.75.
  if ship:orbit:hasnextpatch { set t1 to time:seconds + eta:transition + 86400 * 10. }
  local ut is time:seconds + opt(p, "after", 21600).
  if p:haskey("daysBefore") {
    local arrival is t1.
    if found { set arrival to time:seconds + eta:transition. }
    else { set arrival to closest_approach(tgt, time:seconds, t1, 60)["t"]. }
    set ut to max(time:seconds + 600, arrival - p["daysBefore"] * 21600).
  }
  local nd is add_node(ut, 0, 0, 0).
  local function miss {
    return transfer_miss(nd, tgt, tgtPe, ut, t1).
  }
  say("Planning a course correction (this takes a minute or two)").
  local oldIpu is config:ipu.
  set config:ipu to 2000.
  local leftOver is refine_node(nd, miss@, tol, list(20, 5, 1, 0.2, 0.05), 60, list("pro", "rad", "nrm")).
  set config:ipu to oldIpu.
  if leftOver < 1e9 {
    say("Correction " + round(nd:deltav:mag, 1) + " m/s: " + tgt:name + " Pe off by " + round(leftOver / 1000) + " km").
  } else {
    say("Correction " + round(nd:deltav:mag, 1) + " m/s: closest approach " + round((leftOver - 1e9) / 1000) + " km (no encounter yet)").
  }
  if nd:deltav:mag < 0.05 { remove nd. return. }
  exec_node(true, 0.05, opt(p, "minStage", 0)).
}
main().

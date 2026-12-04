// lib_planet - interplanetary transfers (Duna, Jool, ...).
// Assumes the craft starts in a low, roughly equatorial orbit around its
// home planet (Kerbin) and the target orbits the same star.
// kOS predicts positions as if planned nodes will be flown exactly, so
// test burns can be scored on how close they bring the craft to the target.
@lazyglobal off.

// Angle (0-360) that b is ahead of a, both orbiting the same parent.
global function phase_between {
  parameter a, b.
  local par is a:body.
  local ra is a:position - par:position.
  local rb is b:position - par:position.
  local ang is vang(ra, rb).
  if vdot(rb, a:velocity:orbit) < 0 { set ang to 360 - ang. }
  return ang.
}

// Universal time of the next Hohmann window from the home planet to tgt.
// Returns lex("ut", .., "transfer", flight time s).
global function next_window {
  parameter homePlanet, tgt.
  local star is homePlanet:body.
  local r1 is homePlanet:orbit:semimajoraxis.
  local r2 is tgt:orbit:semimajoraxis.
  local aT is (r1 + r2) / 2.
  local tTransfer is constant:pi * sqrt(aT ^ 3 / star:mu).
  local wHome is 360 / homePlanet:orbit:period.
  local wTgt is 360 / tgt:orbit:period.
  local need is wrap360(180 - wTgt * tTransfer).
  local rel is wHome - wTgt.
  local diff is wrap360(phase_between(homePlanet, tgt) - need).
  if rel < 0 { set diff to wrap360(need - phase_between(homePlanet, tgt)). }
  return lex("ut", time:seconds + diff / abs(rel), "transfer", tTransfer).
}

// Closest distance (m) between the craft's predicted path and tgt between
// times t0 and t1, from n samples then a local refine. Returns lex("d", "t").
global function closest_approach {
  parameter tgt, t0, t1, n is 60.
  local stepT is (t1 - t0) / n.
  local bestT is t0.
  local bestD is 1e20.
  from { local i is 0. } until i > n step { set i to i + 1. } do {
    local t is t0 + i * stepT.
    local d is (positionat(ship, t) - positionat(tgt, t)):mag.
    if d < bestD { set bestD to d. set bestT to t. }
  }
  local lo is bestT - stepT.
  local hi is bestT + stepT.
  from { local i is 0. } until i >= 16 step { set i to i + 1. } do {
    local m1 is lo + (hi - lo) / 3.
    local m2 is hi - (hi - lo) / 3.
    if (positionat(ship, m1) - positionat(tgt, m1)):mag < (positionat(ship, m2) - positionat(tgt, m2)):mag {
      set hi to m2.
    } else {
      set lo to m1.
    }
  }
  local tc is (lo + hi) / 2.
  return lex("d", (positionat(ship, tc) - positionat(tgt, tc)):mag, "t", tc).
}

// The orbit around the star after a node: the node's patch, then the next.
global function star_patch {
  parameter nd, star.
  if nd:orbit:body = star { return nd:orbit. }
  if nd:orbit:hasnextpatch and nd:orbit:nextpatch:body = star { return nd:orbit:nextpatch. }
  return false.
}

// Score a planned path to tgt: encounter -> how far the periapsis there is
// from tgtPe; no encounter -> 1e9 + closest approach distance.
global function transfer_miss {
  parameter nd, tgt, tgtPe, t0, t1.
  local o is nd:orbit.
  local found is false.
  from { local i is 0. } until i >= 3 or found or not o:hasnextpatch step { set i to i + 1. } do {
    set o to o:nextpatch.
    if o:body = tgt { set found to true. }
  }
  if found { return abs(o:periapsis - tgtPe). }
  return 1e9 + closest_approach(tgt, t0, t1, 40)["d"].
}

// Ejection node from a low parking orbit around the home planet, at about
// time ut, towards tgt. Tries burn points round one parking orbit and keeps
// the one that throws the craft furthest out (or in, for inner planets),
// then tunes the burn on how close it passes tgt, then on the periapsis
// there. Returns the node, or false.
global function node_ejection {
  parameter tgt, tgtPe, ut, tTransfer.
  local homePlanet is ship:body.
  local star is homePlanet:body.
  local outward is tgt:orbit:semimajoraxis > homePlanet:orbit:semimajoraxis.
  local aT is (homePlanet:orbit:semimajoraxis + tgt:orbit:semimajoraxis) / 2.
  local vInf is abs(vis_viva(homePlanet:orbit:semimajoraxis, aT, star) - homePlanet:orbit:velocity:orbit:mag).
  local rPark is ship:orbit:semimajoraxis.
  local dv is sqrt(vInf ^ 2 + 2 * homePlanet:mu / rPark) - ship:velocity:orbit:mag.

  local function throw_of {
    parameter t.
    local nd is add_node(t, 0, 0, dv).
    local sp is star_patch(nd, star).
    local res is -1e20.
    if not sp:istype("Boolean") {
      if outward { set res to sp:apoapsis. } else { set res to -sp:periapsis. }
    }
    remove nd.
    wait 0.
    return res.
  }
  local per is ship:orbit:period.
  local bestT is -1.
  local bestV is -1e20.
  from { local i is 0. } until i >= 36 step { set i to i + 1. } do {
    local t is ut - per / 2 + i * per / 36.
    if t > time:seconds + 300 {
      local thrown is throw_of(t).
      if thrown > bestV { set bestV to thrown. set bestT to t. }
    }
  }
  if bestT < 0 { return false. }
  local nd is add_node(bestT, 0, 0, dv).
  // 1. Get the far point of the solar orbit to the target's distance.
  local function reach {
    local sp is star_patch(nd, star).
    if sp:istype("Boolean") { return 1e15. }
    if outward { return abs(sp:apoapsis + star:radius - tgt:orbit:semimajoraxis). }
    return abs(sp:periapsis + star:radius - tgt:orbit:semimajoraxis).
  }
  refine_node(nd, reach@, 1e6, list(10, 2, 0.5)).
  // 2. Tune on how close it gets to the target, then the periapsis there.
  local t0 is nd:time + tTransfer * 0.6.
  local t1 is nd:time + tTransfer * 1.4.
  local function miss {
    return transfer_miss(nd, tgt, tgtPe, t0, t1).
  }
  refine_node(nd, miss@, max(tgtPe * 0.05, 5000), list(2, 0.5, 0.1, 0.02), 60, list("pro", "rad", "nrm")).
  return nd.
}

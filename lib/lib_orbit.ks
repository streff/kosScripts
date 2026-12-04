// lib_orbit - orbital maths and node builders.
// These only CREATE nodes; run exec_node() to fly them.
@lazyglobal off.

// Speed at radius r on an orbit with semi-major axis a (vis-viva).
// Works for hyperbolic orbits too (a is negative there).
global function vis_viva {
  parameter rad, a, bod is ship:body.
  return sqrt(bod:mu * (2 / rad - 1 / a)).
}

// Seconds until the orbit reaches true anomaly ta (elliptical orbits only).
global function eta_to_ta {
  parameter orb, ta.
  local e is orb:eccentricity.
  local function mean_anom {
    parameter t.
    local ea is 2 * arctan2(sqrt(1 - e) * sin(t / 2), sqrt(1 + e) * cos(t / 2)).
    return wrap360(ea - e * sin(ea) * constant:radtodeg).
  }
  return wrap360(mean_anom(ta) - mean_anom(orb:trueanomaly)) / 360 * orb:period.
}

// --- Apsis changes -----------------------------------------------------

// Node to circularise at "ap" or "pe".
global function node_circularise {
  parameter at is "ap".
  local ut is time:seconds + eta:apoapsis.
  if at = "pe" { set ut to time:seconds + eta:periapsis. }
  local rad is (positionat(ship, ut) - body:position):mag.
  local vNow is velocityat(ship, ut):orbit:mag.
  local vCirc is sqrt(body:mu / rad).
  return add_node(ut, 0, 0, vCirc - vNow).
}

// Node to change one apsis by burning at the opposite one.
//   which = "pe": burn at apoapsis to set the periapsis to newAlt
//   which = "ap": burn at periapsis to set the apoapsis to newAlt
global function node_set_apsis {
  parameter which, newAlt.
  local ut is time:seconds + eta:apoapsis.
  if which = "ap" { set ut to time:seconds + eta:periapsis. }
  local rad is (positionat(ship, ut) - body:position):mag.
  local vNow is velocityat(ship, ut):orbit:mag.
  local newA is (rad + body:radius + newAlt) / 2.
  return add_node(ut, 0, 0, vis_viva(rad, newA) - vNow).
}

// --- Inclination ---------------------------------------------------------

// Node at the next equatorial AN or DN that changes inclination to newInc.
// Doesn't preserve LAN. Returns false if no change is needed.
global function node_set_inclination {
  parameter newInc.
  local di is newInc - obt:inclination.
  if abs(di) < 0.05 { return false. }
  local taAN is wrap360(-obt:argumentofperiapsis).
  local etaAN is eta_to_ta(obt, taAN).
  local etaDN is eta_to_ta(obt, wrap360(taAN + 180)).
  // At the AN a +normal burn raises inclination; at the DN it lowers it.
  local useAN is etaAN < etaDN.
  if min(etaAN, etaDN) < 60 { set useAN to not useAN. }
  local t is etaDN.
  local sgn is -1.
  if useAN { set t to etaAN. set sgn to 1. }
  local ut is time:seconds + t.
  local spd is velocityat(ship, ut):orbit:mag.
  return add_node(ut, 0, sgn * spd * sin(di), spd * (cos(di) - 1)).
}

// --- Transfers -------------------------------------------------------------

// Angle (0-360) that tgt is ahead of the ship around the shared parent body.
// Assumes roughly coplanar orbits.
global function phase_angle {
  parameter tgt.
  local rs is ship:position - body:position.
  local rt is tgt:position - body:position.
  local a is vang(rs, rt).
  if vdot(rt, ship:velocity:orbit) < 0 { set a to 360 - a. }
  return a.
}

// Node for a Hohmann transfer to a body (or vessel) orbiting the same parent.
// Then nudges prograde dv until there's an encounter, if tgt is a body.
global function node_hohmann {
  parameter tgt.
  local r1 is ship:orbit:semimajoraxis.
  local r2 is tgt:orbit:semimajoraxis.
  local aT is (r1 + r2) / 2.
  local tTransfer is constant:pi * sqrt(aT ^ 3 / body:mu).
  local wShip is 360 / ship:orbit:period.
  local wTgt is 360 / tgt:orbit:period.
  local phaseNeeded is wrap360(180 - wTgt * tTransfer).
  local rel is wShip - wTgt.
  local diff is wrap360(phase_angle(tgt) - phaseNeeded).
  if rel < 0 { set diff to wrap360(phaseNeeded - phase_angle(tgt)). }
  local wait_s is diff / abs(rel).
  if wait_s < 120 { set wait_s to wait_s + 360 / abs(rel). }

  local ut is time:seconds + wait_s.
  local rNode is (positionat(ship, ut) - body:position):mag.
  local dv is vis_viva(rNode, (rNode + r2) / 2) - velocityat(ship, ut):orbit:mag.
  local nd is add_node(ut, 0, 0, dv).

  if tgt:istype("Body") and not has_encounter(nd, tgt) {
    refine_encounter(nd, tgt).
  }
  return nd.
}

global function has_encounter {
  parameter nd, tgt.
  return nd:orbit:hasnextpatch and nd:orbit:nextpatch:body = tgt.
}

// Crude search: step prograde dv up, then down, until there's an encounter.
// (Uses flags rather than RETURN inside loops, to keep kOS happy.)
global function refine_encounter {
  parameter nd, tgt, stepDv is 0.5, maxSteps is 40.
  local base is nd:prograde.
  local found is false.
  for dir in list(1, -1) {
    local i is 1.
    until found or i > maxSteps {
      set nd:prograde to base + dir * i * stepDv.
      wait 0.
      set found to has_encounter(nd, tgt).
      set i to i + 1.
    }
  }
  if not found { set nd:prograde to base. }
  return found.
}

// Generic node tuner: nudges the node's prograde and radial dv, keeping each
// nudge that lowers scoreFn (a delegate returning "how wrong", lower is
// better), with shrinking step sizes. Stops once the score is below goal.
// comps: which node components to nudge: "pro", "rad", "nrm".
global function refine_node {
  parameter nd, scoreFn, goal, steps is list(1, 0.2, 0.05), maxIter is 60, comps is list("pro", "rad").
  local function nudge {
    parameter comp, d.
    if comp = "pro" { set nd:prograde to nd:prograde + d. }
    else if comp = "nrm" { set nd:normal to nd:normal + d. }
    else { set nd:radialout to nd:radialout + d. }
    wait 0.
  }
  local best is scoreFn:call().
  for stepSize in steps {
    local improved is true.
    local iter is 0.
    until not improved or iter > maxIter or best < goal {
      set improved to false.
      set iter to iter + 1.
      for comp in comps {
        for dir in list(1, -1) {
          if not improved {
            nudge(comp, dir * stepSize).
            local s is scoreFn:call().
            if s < best {
              set best to s.
              set improved to true.
            } else {
              nudge(comp, -dir * stepSize).
            }
          }
        }
      }
    }
  }
  return best.
}

// Fine-tune a transfer node so the periapsis at the next body (tgt) comes
// out near tgtPe (m above its surface). Stops within 2% (or 1 km).
// Returns the periapsis it ended up with, or -1 if there's no encounter.
global function refine_periapsis {
  parameter nd, tgt, tgtPe, steps is list(1, 0.2, 0.05).
  local function score {
    if not has_encounter(nd, tgt) { return 1e12. }
    return abs(nd:orbit:nextpatch:periapsis - tgtPe).
  }
  refine_node(nd, score@, max(tgtPe * 0.02, 1000), steps).
  if has_encounter(nd, tgt) { return nd:orbit:nextpatch:periapsis. }
  return -1.
}

// Seconds from now until the ship first drops to altitude altM (searching
// up to the next periapsis). Returns -1 if it never gets that low.
global function time_to_altitude {
  parameter altM.
  local t0 is time:seconds.
  local t1 is t0 + eta:periapsis.
  local function alt_at {
    parameter t.
    return (positionat(ship, t) - body:position):mag - body:radius.
  }
  if alt_at(t1) > altM { return -1. }
  if ship:altitude <= altM { return 0. }
  from { local i is 0. } until i >= 40 step { set i to i + 1. } do {
    local mid is (t0 + t1) / 2.
    if alt_at(mid) > altM { set t0 to mid. } else { set t1 to mid. }
  }
  return t0 - time:seconds.
}

// --- Return from a moon ----------------------------------------------------

// Node that escapes the current moon and drops the orbit around its parent
// to a periapsis of tgtPe (e.g. 30 km at Kerbin for re-entry). Works from
// either orbit direction: it tries ejection times round one whole orbit and
// keeps the one that gives the closest parent periapsis, then fine-tunes.
// Returns the node, or false if no ejection was found.
global function node_return {
  parameter tgtPe.
  local moon is ship:body.
  local parentBody is moon:body.
  local rMoon is moon:orbit:semimajoraxis.
  local rPe is parentBody:radius + tgtPe.
  // Speed we need relative to the moon once clear of it: the moon's own
  // orbital speed minus the apoapsis speed of the drop-down orbit.
  local vAp is sqrt(parentBody:mu * (2 / rMoon - 2 / (rMoon + rPe))).
  local vInf is moon:orbit:velocity:orbit:mag - vAp.
  local rShip is ship:orbit:semimajoraxis.
  local dv is sqrt(vInf ^ 2 + 2 * moon:mu / rShip) - ship:velocity:orbit:mag.

  local function miss_at {
    parameter ut.
    local nd is add_node(ut, 0, 0, dv).
    local m is 1e15.
    if nd:orbit:hasnextpatch and nd:orbit:nextpatch:body = parentBody {
      set m to abs(nd:orbit:nextpatch:periapsis - tgtPe).
    }
    remove nd.
    wait 0.
    return m.
  }
  local stepT is ship:orbit:period / 36.
  local bestT is -1.
  local bestMiss is 1e15.
  from { local i is 0. } until i >= 36 step { set i to i + 1. } do {
    local ut is time:seconds + 120 + i * stepT.
    local m is miss_at(ut).
    if m < bestMiss { set bestMiss to m. set bestT to ut. }
  }
  if bestT < 0 { return false. }
  // Refine the timing around the best sample.
  local t is bestT - stepT.
  local tEnd is bestT + stepT.
  until t > tEnd {
    if t > time:seconds + 60 {
      local m is miss_at(t).
      if m < bestMiss { set bestMiss to m. set bestT to t. }
    }
    set t to t + stepT / 8.
  }
  local nd is add_node(bestT, 0, 0, dv).
  refine_periapsis(nd, parentBody, tgtPe, list(5, 1, 0.2, 0.05)).
  return nd.
}

// --- Burn vectors and plane changes ------------------------------------------

// Make a node at ut that changes velocity by the vector dvVec (ship-raw).
// Works out the node's prograde/normal/radial directions by test nodes
// rather than assuming kOS's axis handedness. Returns the node.
global function node_from_vector {
  parameter ut, dvVec.
  local function axis {
    parameter r0, n0, p0.
    local t is add_node(ut, r0, n0, p0).
    local d is t:deltav:normalized.
    remove t.
    return d.
  }
  local pro is axis(0, 0, 1).
  local nrm is axis(0, 1, 0).
  local rad is axis(1, 0, 0).
  return add_node(ut, vdot(dvVec, rad), vdot(dvVec, nrm), vdot(dvVec, pro)).
}

// Node that rotates the orbit into the plane of tgt (a body or vessel
// orbiting the same parent), at the next point where the ship crosses that
// plane. Keeps the ship's direction round the parent. Returns false if the
// planes already match within minAngle degrees.
global function node_match_plane {
  parameter tgt, minAngle is 0.05.
  local function normal_of {
    parameter pos, vel.
    return vcrs(pos, vel):normalized.
  }
  local nShip is normal_of(ship:position - body:position, ship:velocity:orbit).
  local nTgt is normal_of(tgt:position - body:position, tgt:velocity:orbit).
  if vdot(nShip, nTgt) < 0 { set nTgt to -nTgt. }
  local relInc is vang(nShip, nTgt).
  say("Plane difference to " + tgt:name + ": " + round(relInc, 2) + " deg", false).
  if relInc < minAngle { return false. }

  // Height above the target plane at time t; the node is where it changes sign.
  local function side {
    parameter t.
    return vdot(positionat(ship, t) - body:position, nTgt).
  }
  local t0 is time:seconds + 120.
  local stepT is ship:orbit:period / 90.
  local tA is t0.
  local sA is side(tA).
  local found is false.
  local tB is tA.
  until found or tA > t0 + ship:orbit:period {
    set tB to tA + stepT.
    local sB is side(tB).
    if sA * sB <= 0 { set found to true. } else { set tA to tB. set sA to sB. }
  }
  if not found { return false. }
  from { local i is 0. } until i >= 30 step { set i to i + 1. } do {
    local mid is (tA + tB) / 2.
    if side(mid) * sA <= 0 { set tB to mid. } else { set tA to mid. set sA to side(mid). }
  }
  local ut is (tA + tB) / 2.
  local vNow is velocityat(ship, ut):orbit.
  local vWant is vxcl(nTgt, vNow):normalized * vNow:mag.
  return node_from_vector(ut, vWant - vNow).
}

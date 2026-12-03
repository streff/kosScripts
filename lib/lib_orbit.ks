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

// Fine-tune a transfer node's prograde and radial dv so the periapsis at the
// target body comes out near tgtPe (m above the surface). Simple coordinate
// search: try a nudge each way, keep it if it helps, shrink the step size.
// Stops once within 2% (or 1 km). Returns the periapsis it ended up with.
global function refine_periapsis {
  parameter nd, tgt, tgtPe, maxIter is 60.
  local function score {
    if not has_encounter(nd, tgt) { return 1e12. }
    return abs(nd:orbit:nextpatch:periapsis - tgtPe).
  }
  local function nudge {
    parameter comp, d.
    if comp = "pro" { set nd:prograde to nd:prograde + d. }
    else { set nd:radialout to nd:radialout + d. }
    wait 0.
  }
  local goal is max(tgtPe * 0.02, 1000).
  local best is score().
  for stepSize in list(1, 0.2, 0.05) {
    local improved is true.
    local iter is 0.
    until not improved or iter > maxIter or best < goal {
      set improved to false.
      set iter to iter + 1.
      for comp in list("pro", "rad") {
        for dir in list(1, -1) {
          if not improved {
            nudge(comp, dir * stepSize).
            local s is score().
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
  if has_encounter(nd, tgt) { return nd:orbit:nextpatch:periapsis. }
  return -1.
}

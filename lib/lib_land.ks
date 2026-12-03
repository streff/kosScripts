// lib_land - terrain checks and timing for landings on airless bodies.
// Works in vectors and metres rather than lat/lng degrees, which fixes the old
// scripts treating a degree of longitude as the same distance as a degree of
// latitude.
@lazyglobal off.

// Safe periapsis for the deorbit coast: clears the highest terrain.
global function safe_low_alt {
  local known is lex("Mun", 10000, "Minmus", 7000, "Ike", 14000, "Gilly", 7000,
    "Moho", 7500, "Dres", 7000, "Vall", 9000, "Tylo", 13500, "Bop", 23000,
    "Pol", 6500, "Eeloo", 5000).
  if known:haskey(body:name) { return known[body:name]. }
  return body:radius * 0.05.
}

// Ground distance in metres between two GeoCoordinates on this body.
global function geo_dist {
  parameter g1, g2.
  local hav is sin((g2:lat - g1:lat) / 2) ^ 2
    + cos(g1:lat) * cos(g2:lat) * sin((g2:lng - g1:lng) / 2) ^ 2.
  return 2 * body:radius * arcsin(sqrt(min(1, hav))) * constant:degtorad.
}

// Ground slope in degrees at a spot, from four terrain samples d metres away.
global function slope_at {
  parameter geo, d is 5.
  local c is geo:position.
  local upv is (c - body:position):normalized.
  local nv is vxcl(upv, north:vector):normalized.
  local ev is vcrs(upv, nv):normalized.
  local pN is body:geopositionof(c + nv * d):position.
  local pS is body:geopositionof(c - nv * d):position.
  local pE is body:geopositionof(c + ev * d):position.
  local pW is body:geopositionof(c - ev * d):position.
  local a is vang(vcrs(pN - pS, pE - pW), upv).
  return min(a, 180 - a).
}

// Search outward from centre in rings for the nearest spot flatter than
// maxSlope. Returns the first flat one found, or the flattest seen.
global function find_flat_spot {
  parameter centre, maxSlope is 5, maxRadius is 400, ringStep is 40.
  local c is centre:position.
  local upv is (c - body:position):normalized.
  local nv is vxcl(upv, north:vector):normalized.
  local ev is vcrs(upv, nv):normalized.
  local best is centre.
  local bestSlope is slope_at(centre).
  local rad is ringStep.
  until bestSlope < maxSlope or rad > maxRadius {
    from { local k is 0. } until k >= 8 or bestSlope < maxSlope step { set k to k + 1. } do {
      local ang is k * 45.
      local cand is body:geopositionof(c + (nv * cos(ang) + ev * sin(ang)) * rad).
      local s is slope_at(cand).
      if s < bestSlope {
        set best to cand.
        set bestSlope to s.
      }
    }
    set rad to rad + ringStep.
  }
  say("Landing spot: slope " + round(bestSlope, 1) + " deg, "
    + round(geo_dist(centre, best)) + " m from aim point", false).
  return best.
}

// Universal time for a retrograde deorbit burn (down to periapsis lowAlt) so
// that periapsis falls over the target, allowing for the body turning
// underneath. Assumes a near-circular orbit whose ground track passes near
// the target. Returns lex("ut", burn time, "miss", closest ground miss in m).
global function deorbit_time {
  parameter tgt, lowAlt.
  local now is time:seconds.
  local rad is ship:orbit:semimajoraxis.
  local aNew is (rad + body:radius + lowAlt) / 2.
  local halfNew is constant:pi * sqrt(aNew ^ 3 / body:mu).
  local halfOld is ship:orbit:period / 2.
  local function miss_at {
    parameter tb.
    // Periapsis lands where the old orbit would be half an orbit later.
    local geo is body:geopositionof(positionat(ship, tb + halfOld)).
    local turned is 360 * (tb + halfNew - now) / body:rotationperiod.
    return geo_dist(latlng(geo:lat, geo:lng - turned), tgt).
  }
  local bestT is now + 120.
  local bestMiss is miss_at(bestT).
  local stepT is 10.
  local t is bestT.
  until t > now + 120 + ship:orbit:period {
    local m is miss_at(t).
    if m < bestMiss { set bestMiss to m. set bestT to t. }
    set t to t + stepT.
  }
  // Refine around the best coarse sample.
  set t to bestT - stepT.
  local tEnd is bestT + stepT.
  until t > tEnd {
    local m is miss_at(t).
    if m < bestMiss { set bestMiss to m. set bestT to t. }
    set t to t + 0.5.
  }
  return lex("ut", bestT, "miss", bestMiss).
}

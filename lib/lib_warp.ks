// lib_warp - time warp that actually waits.
// The built-in WARPTO() returns immediately, so scripts carried on while the
// game was still warping. These functions block until the warp is over.
@lazyglobal off.

// Warp until universal time ut (minus a safety lead), then stop cleanly.
// Asks KSP's own warp-to first, then keeps watching: if the game isn't
// warping for 3 s while there's still a while to go (it refused, or dropped
// out part way), it sets the rails warp rate itself, stepping down as the
// time gets close.
global function warp_to_time {
  parameter ut, lead is 0.
  local t is ut - lead.
  if t - time:seconds < 5 { return. }
  kuniverse:timewarp:warpto(t).
  local rates is kuniverse:timewarp:railsratelist.
  local lastWarping is time:seconds.
  local manual is false.
  until time:seconds >= t - 1 {
    local remaining is t - time:seconds.
    if not manual {
      if kuniverse:timewarp:rate > 1 {
        set lastWarping to time:seconds.
      } else if remaining > 30 and time:seconds - lastWarping > 3 {
        say("Warp stopped - warping manually", false).
        set kuniverse:timewarp:mode to "RAILS".
        set manual to true.
      }
    }
    if manual {
      // Highest rate that still leaves about 5 real seconds to go.
      local lvl is 0.
      from { local i is 1. } until i >= rates:length step { set i to i + 1. } do {
        if remaining > rates[i] * 5 { set lvl to i. }
      }
      if kuniverse:timewarp:warp <> lvl { set kuniverse:timewarp:warp to lvl. }
    }
    wait 0.2.
  }
  kuniverse:timewarp:cancelwarp().
  wait until kuniverse:timewarp:issettled.
}

global function warp_for {
  parameter seconds.
  warp_to_time(time:seconds + seconds).
}

// Warp to just after the next SOI change. Returns false if there isn't one.
global function warp_to_soi {
  parameter after is 10.
  if not ship:orbit:hasnextpatch { return false. }
  local startBody is ship:body.
  warp_to_time(time:seconds + eta:transition + after).
  wait until ship:body <> startBody.
  return true.
}

// Seconds from now until the craft is in sunlight, searching ahead up to
// maxS seconds. Landed: until the sun is minElev degrees above the horizon
// (allowing for the body turning). In orbit: until it leaves the body's
// shadow. Returns 0 if it's already in sunlight, -1 if not found.
global function time_to_sunlight {
  parameter minElev is 5, maxS is 0.
  local landed is ship:status = "LANDED" or ship:status = "SPLASHED" or ship:status = "PRELAUNCH".
  local now is time:seconds.
  local function lit_at {
    parameter t.
    local sunDir is (positionat(Sun, t) - positionat(body, t)):normalized.
    if landed {
      local turned is 360 * (t - now) / body:rotationperiod.
      local site is latlng(ship:geoposition:lat, ship:geoposition:lng + turned).
      local upAt is (site:position - body:position):normalized.
      return 90 - vang(upAt, sunDir) >= minElev.
    }
    local rel is positionat(ship, t) - positionat(body, t).
    return vdot(rel, sunDir) > 0 or vxcl(sunDir, rel):mag > body:radius.
  }
  if lit_at(now) { return 0. }
  if maxS <= 0 {
    if landed { set maxS to body:rotationperiod * 1.5. } else { set maxS to ship:orbit:period. }
  }
  local stepT is maxS / 300.
  local t is now.
  until lit_at(t) or t > now + maxS { set t to t + stepT. }
  if t > now + maxS { return -1. }
  // Refine to within a few seconds.
  local tLo is t - stepT.
  local tHi is t.
  from { local i is 0. } until i >= 20 step { set i to i + 1. } do {
    local mid is (tLo + tHi) / 2.
    if lit_at(mid) { set tHi to mid. } else { set tLo to mid. }
  }
  return tHi - now.
}

// lib_warp - time warp that actually waits.
// The built-in WARPTO() returns immediately, so scripts carried on while the
// game was still warping. These functions block until the warp is over.
@lazyglobal off.

// Warp until universal time ut (minus a safety lead), then stop cleanly.
// Uses KSP's own warp-to first. If that hasn't started after 2 s (the game
// can refuse it, e.g. just after a burn or while the craft is still
// turning), it falls back to setting the rails warp rate by hand, stepping
// down as the time gets close.
global function warp_to_time {
  parameter ut, lead is 0.
  local t is ut - lead.
  if t - time:seconds < 5 { return. }
  kuniverse:timewarp:warpto(t).
  wait 2.
  if kuniverse:timewarp:rate <= 1 and t - time:seconds > 30 {
    say("Warp didn't start - warping manually", false).
    set kuniverse:timewarp:mode to "RAILS".
    local rates is kuniverse:timewarp:railsratelist.
    until time:seconds >= t - 3 {
      local remaining is t - time:seconds.
      // Highest rate that still leaves about 5 real seconds to go.
      local lvl is 0.
      from { local i is 1. } until i >= rates:length step { set i to i + 1. } do {
        if remaining > rates[i] * 5 { set lvl to i. }
      }
      if kuniverse:timewarp:warp <> lvl { set kuniverse:timewarp:warp to lvl. }
      wait 0.2.
    }
    set kuniverse:timewarp:warp to 0.
  }
  wait until time:seconds >= t - 1.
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

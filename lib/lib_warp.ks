// lib_warp - time warp that actually waits.
// The built-in WARPTO() returns immediately, so scripts carried on while the
// game was still warping. These functions block until the warp is over.
@lazyglobal off.

// Warp until universal time ut (minus a safety lead), then stop cleanly.
global function warp_to_time {
  parameter ut, lead is 0.
  local t is ut - lead.
  if t - time:seconds < 5 { return. }
  kuniverse:timewarp:warpto(t).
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

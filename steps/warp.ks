// warp - time warp that waits until it's finished.
// Options: to = "seconds", "ap", "pe", "soi" or "ut" (required)
//          seconds (for "seconds"), ut (for "ut"), lead = stop this many s early (30)
// Replaces warpTo.ks, which returned straight away while the game kept warping.
@lazyglobal off.
parameter p.

local mode is p["to"].
local lead is opt(p, "lead", 30).
if mode = "seconds" {
  warp_for(p["seconds"]).
} else if mode = "ap" {
  warp_to_time(time:seconds + eta:apoapsis, lead).
} else if mode = "pe" {
  warp_to_time(time:seconds + eta:periapsis, lead).
} else if mode = "soi" {
  if not warp_to_soi() { say("warp: no SOI change ahead"). }
} else if mode = "ut" {
  warp_to_time(p["ut"], lead).
} else {
  say("warp: unknown 'to' value " + mode).
}

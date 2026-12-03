// set_period - fine-tune the orbital period with a gentle burn, so the sats
// in a ring don't drift apart.
// Options: alt = ring altitude, m: target period is a circular orbit there
//          period = target period in s (instead of alt)
//          tol = stop within this many seconds (0.5)
//          accel = burn acceleration, m/s^2 (0.05): turn the engine's
//                  thrust limiter down if it can't throttle this low
//          minStage (0)
@lazyglobal off.
parameter p.

local function main {
  local tgtT is opt(p, "period", 0).
  if p:haskey("alt") {
    set tgtT to 2 * constant:pi * sqrt((body:radius + p["alt"]) ^ 3 / body:mu).
  }
  local tol is opt(p, "tol", 0.5).
  local accel is opt(p, "accel", 0.05).
  local minStage is opt(p, "minStage", 0).
  local err is ship:orbit:period - tgtT.
  say("Period " + round(ship:orbit:period, 1) + " s, target " + round(tgtT, 1) + " s").
  if abs(err) <= tol { return. }
  ensure_thrust(minStage).

  // Too long = burn retrograde; too short = prograde.
  local dirSign is 1.
  if err > 0 { set dirSign to -1. }
  sas off.
  lock steering to dirSign * ship:velocity:orbit.
  wait until vang(ship:facing:vector, dirSign * ship:velocity:orbit) < 2.
  local tset is 0.
  lock throttle to tset.
  until abs(ship:orbit:period - tgtT) <= tol or (ship:orbit:period - tgtT) * err < 0 {
    local acc is max_accel().
    if acc > 0 { set tset to min(1, accel / acc). }
    show(1, "Period error", round(ship:orbit:period - tgtT, 2) + " s").
    wait 0.
  }
  set tset to 0.
  unlock throttle.
  unlock steering.
  set ship:control:pilotmainthrottle to 0.
  say("Period " + round(ship:orbit:period, 2) + " s (target " + round(tgtT, 2) + ")").
}
main().

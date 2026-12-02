// capture - coast into a body's SOI, set a safe periapsis, circularise there.
// Options: body (required), pe = target periapsis in m (30000),
//          minStage (0), circularise (true)
// Replaces intercept.ks.
@lazyglobal off.
parameter p.

local function main {
  local tgtBody is p["body"].
  local tgtPe is opt(p, "pe", 30000).
  local minStage is opt(p, "minStage", 0).

  if ship:body <> tgtBody {
    if not warp_to_soi() {
      say("capture: no SOI change ahead - is there an encounter?").
      return.
    }
  }
  wait until ship:body = tgtBody.
  say("In " + tgtBody:name + " SOI, Pe " + round(ship:periapsis)).

  // Adjust periapsis with low-thrust radial burns: radial-out raises it,
  // radial-in lowers it. Accept within 10%.
  if ship:periapsis < tgtPe * 0.9 or ship:periapsis > tgtPe * 1.1 {
    ensure_thrust(minStage).
    sas off.
    local raise is ship:periapsis < tgtPe.
    local sgn is -1.
    if raise { set sgn to 1. }
    // Radial-out: "up" with the velocity component removed.
    lock steering to sgn * vxcl(ship:velocity:orbit, -body:position):normalized.
    wait until vang(ship:facing:vector, sgn * vxcl(ship:velocity:orbit, -body:position)) < 3.
    local tset is 0.
    lock throttle to tset.
    until (raise and ship:periapsis >= tgtPe) or (not raise and ship:periapsis <= tgtPe) {
      auto_stage(minStage).
      // Gentle throttle: aim for about 10 m/s^2 at most.
      set tset to min(1, 10 / max(max_accel(), 0.01)).
      show(1, "Periapsis", round(ship:periapsis)).
      wait 0.
    }
    set tset to 0.
    unlock throttle.
    unlock steering.
    set ship:control:pilotmainthrottle to 0.
    say("Periapsis set to " + round(ship:periapsis)).
  }

  if opt(p, "circularise", true) {
    node_circularise("pe").
    exec_node(true, 0.1, minStage).
    say("Orbit: " + round(ship:apoapsis) + " x " + round(ship:periapsis)).
  }
}
main().

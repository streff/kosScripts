// lib_engine - staging, thrust, ISP and burn-time maths.
// Replaces the flamecheck/getThrust copies that were in ten scripts.
@lazyglobal off.

// True if an engine has run out of anything it burns (fuel, oxidiser,
// solid fuel...). kOS's thrust figures ignore fuel, and KSP may not flag a
// dry engine as flamed out while the throttle is low, so check directly.
// Electric charge is ignored (Kerbalism engines may list it).
global function engine_starved {
  parameter e.
  if e:flameout { return true. }
  local dry is false.
  for r in e:consumedresources:values {
    if r:name <> "ElectricCharge" and r:amount < 0.001 { set dry to true. }
  }
  return dry.
}

// Thrust from engines that are lit AND still have fuel.
global function usable_thrust {
  local f is 0.
  for e in ship:engines {
    if e:ignition and not engine_starved(e) { set f to f + e:availablethrust. }
  }
  return f.
}

// Stage if a lit engine is dry / flamed out, or nothing can produce thrust.
// Never stages at or below minStage (protects the lander, chutes...), but
// says once if it's stuck there.
global AUTOSTAGE_WARNED is false.
global function auto_stage {
  parameter minStage is 0.
  if not stage:ready { return false. }
  local need is usable_thrust() = 0.
  for e in ship:engines {
    if e:ignition and engine_starved(e) { set need to true. }
  }
  if not need { return false. }
  if stage:number <= minStage {
    if usable_thrust() = 0 and not AUTOSTAGE_WARNED {
      say("Out of fuel and at minStage " + minStage + " - not staging").
      set AUTOSTAGE_WARNED to true.
    }
    return false.
  }
  say("Staging: engine dry", false).
  stage.
  wait until stage:ready.
  return true.
}

// Make sure at least one engine is lit, staging if needed.
global function ensure_thrust {
  parameter minStage is 0.
  until usable_thrust() > 0 or stage:number <= minStage {
    stage.
    wait until stage:ready.
    wait 0.5.
  }
  return usable_thrust() > 0.
}

// Thrust-weighted average ISP of the engines currently burning.
global function current_isp {
  local f is 0.
  local fOverIsp is 0.
  for e in ship:engines {
    if e:ignition and not engine_starved(e) and e:isp > 0 {
      set f to f + e:availablethrust.
      set fOverIsp to fOverIsp + e:availablethrust / e:isp.
    }
  }
  if fOverIsp = 0 { return 0. }
  return f / fOverIsp.
}

// Seconds needed to change velocity by dv with the current engines
// (rocket equation, so it accounts for mass dropping during the burn).
// Returns -1 if there's no thrust.
global function burn_time {
  parameter dv.
  local f is usable_thrust().
  if f <= 0 { return -1. }
  local isp is current_isp().
  if isp <= 0 { return dv * ship:mass / f. }
  local ve is isp * constant:g0.
  return ship:mass * ve / f * (1 - constant:e ^ (-dv / ve)).
}

// Max acceleration available right now (m/s^2).
global function max_accel {
  if ship:mass = 0 { return 0. }
  return usable_thrust() / ship:mass.
}

// Throttle setting that gives a target thrust-to-weight ratio.
global function twr_throttle {
  parameter twr.
  local f is usable_thrust().
  if f <= 0 { return 1. }
  return min(1, max(0, twr * ship:mass * local_g() / f)).
}

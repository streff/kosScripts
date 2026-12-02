// lib_engine - staging, thrust, ISP and burn-time maths.
// Replaces the flamecheck/getThrust copies that were in ten scripts.
@lazyglobal off.

// Stage if an active engine has flamed out or nothing is producing thrust.
// Never stages at or below minStage (protects parachutes / landing stage).
global function auto_stage {
  parameter minStage is 0.
  if not stage:ready or stage:number <= minStage { return false. }
  local need is ship:availablethrust = 0.
  for e in ship:engines {
    if e:ignition and e:flameout { set need to true. }
  }
  if need {
    stage.
    wait until stage:ready.
    return true.
  }
  return false.
}

// Make sure at least one engine is lit, staging if needed.
global function ensure_thrust {
  parameter minStage is 0.
  until ship:availablethrust > 0 or stage:number <= minStage {
    stage.
    wait until stage:ready.
    wait 0.5.
  }
  return ship:availablethrust > 0.
}

// Thrust-weighted average ISP of the engines currently burning.
global function current_isp {
  local f is 0.
  local fOverIsp is 0.
  for e in ship:engines {
    if e:ignition and not e:flameout and e:isp > 0 {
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
  local f is ship:availablethrust.
  if f <= 0 { return -1. }
  local isp is current_isp().
  if isp <= 0 { return dv * ship:mass / f. }
  local ve is isp * constant:g0.
  return ship:mass * ve / f * (1 - constant:e ^ (-dv / ve)).
}

// Max acceleration available right now (m/s^2).
global function max_accel {
  if ship:mass = 0 { return 0. }
  return ship:availablethrust / ship:mass.
}

// Throttle setting that gives a target thrust-to-weight ratio.
global function twr_throttle {
  parameter twr.
  local f is ship:availablethrust.
  if f <= 0 { return 1. }
  return min(1, max(0, twr * ship:mass * local_g() / f)).
}

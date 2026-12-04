// launch - from the pad to a circular orbit.
// Options (all optional):
//   alt        target orbit altitude, m                    (80000)
//   heading    compass heading, 90 = east                  (90)
//   turnStart  altitude to start pitching over, m          (250)
//   turnEnd    altitude where pitch reaches 0, m           (70% of atmosphere)
//   shape      gravity-turn curve; lower = turns earlier   (0.5)
//   maxTwr     cap thrust-to-weight in the lower atmosphere (2.0)
//   fairings   jettison fairings at this altitude, m (85% of atmosphere)
//   fairingStage  stage number holding the fairings, for craft that drop
//              them by staging (e.g. 1). Fired once, at the fairing altitude,
//              and only once the stage above it is the one running - so it
//              can never fire the upper-stage separation by mistake.
//              Leave out to press each fairing's deploy button instead.
//   minStage   never auto-stage below this stage number   (0)
//   spool      light the liquid engines first and wait for them to reach
//              ~90% thrust before releasing the clamps / lighting the
//              boosters (true)
//   log        detailed CSV log to 0:/logs/launch_<time>.csv (true):
//              10 rows/s for the first 15 s, then 2 rows/s
// FAR makes aerodynamics harsher than stock, so if a rocket flips, try a
// larger shape (e.g. 0.6) or a lower maxTwr first.
// Airless bodies (Mun, Minmus): heights are measured from the ground
// (radar) not sea level, turnEnd defaults to 3000 m above the ground, and
// the pitch stays at least 20 deg until the apoapsis clears the highest
// terrain. Use a lower "alt" there, e.g. 20000 on the Mun.
// Replaces launch.ks: the undefined "ascentthrottle1" call and the wrong
// gravity formula (alt + R^2 instead of (alt + R)^2) are gone.
@lazyglobal off.
parameter p is lex().

local function main {
  local airless is not body:atm:exists.
  local atm is max(body:atm:height, 1000).
  local tgtAlt is opt(p, "alt", 80000).
  local hdg is opt(p, "heading", 90).
  local turnStart is opt(p, "turnStart", 250).
  local turnEnd is opt(p, "turnEnd", atm * 0.7).
  if airless {
    set turnStart to opt(p, "turnStart", 100).
    set turnEnd to opt(p, "turnEnd", 3000).
    set atm to 0.
  }
  local shape is opt(p, "shape", 0.5).
  local maxTwr is opt(p, "maxTwr", 2.0).
  local fairingAlt is opt(p, "fairings", atm * 0.85).
  local minStage is opt(p, "minStage", 0).
  local doLog is opt(p, "log", true).

  if ship:periapsis > max(atm, safe_low_alt() * 0.5) and ship:status = "ORBITING" {
    say("Already in orbit - skipping launch").
    return.
  }

  // Fairing jettison. Returns true once done (or nothing to do yet = false).
  local fairingsDone is false.
  local function try_jettison {
    if fairingsDone or airless or ship:altitude < fairingAlt { return fairingsDone. }
    if p:haskey("fairingStage") {
      if stage:number = p["fairingStage"] + 1 and stage:ready {
        stage.
        say("Fairings: staged (now stage " + stage:number + ")").
        set fairingsDone to true.
      }
    } else {
      say("Fairings: " + deploy_fairings() + " deployed").
      set fairingsDone to true.
    }
    return fairingsDone.
  }

  local function pitch_now {
    local h is ship:altitude.
    if airless { set h to alt:radar. }
    if h < turnStart { return 90. }
    local frac is min(1, (h - turnStart) / (turnEnd - turnStart)).
    local pch is max(0, 90 * (1 - frac ^ shape)).
    if airless and ship:apoapsis < safe_low_alt() { set pch to max(pch, 20). }
    return pch.
  }

  // --- Logging -----------------------------------------------------------
  local liftT is time:seconds.
  local lastLog is 0.
  local function lrow {
    parameter phase, ev is "".
    if not doLog { return. }
    local fast is time:seconds - liftT < 15.
    if ev = "" and time:seconds - lastLog < 0.5 and not (fast and time:seconds - lastLog >= 0.1) { return. }
    local pitchAct is 90 - vang(up:vector, ship:facing:vector).
    local aoa is 0.
    if ship:velocity:surface:mag > 1 { set aoa to vang(ship:facing:vector, ship:srfprograde:vector). }
    local wgt is ship:mass * local_g().
    tlog(round(missiontime, 2) + "," + phase + "," + round(ship:altitude) + "," + round(alt:radar, 1) + ","
      + round(ship:verticalspeed, 2) + "," + round(ship:velocity:surface:mag, 1) + ","
      + round(ship:apoapsis) + "," + round(ship:periapsis) + "," + round(pitch_now(), 1) + ","
      + round(pitchAct, 1) + "," + round(aoa, 1) + "," + round(ship:q * constant:atmtokpa, 2) + ","
      + round(throttle, 3) + "," + round(ship:thrust / wgt, 2) + "," + stage:number + ","
      + round(ship:mass, 2) + "," + ev).
    set lastLog to time:seconds.
  }
  if doLog {
    tlog_start("launch", "t,phase,alt,radar,vs,srfSpeed,ap,pe,pitchWant,pitchAct,aoa,qKpa,throttle,twr,stage,mass,event").
    say("Logging to " + TLOG_NAME, false).
  }

  sas off.
  // Throttle stays at 0 through the countdown: on the Mun the lander's
  // engine is still lit from landing, so full throttle here meant lift-off
  // on "3".
  local tset is 0.
  lock throttle to tset.
  lock steering to heading(hdg, pitch_now()).

  if ship:status = "PRELAUNCH" or ship:status = "LANDED" {
    from { local i is 3. } until i = 0 step { set i to i - 1. } do {
      say("Launch in " + i).
      wait 1.
    }
    set liftT to time:seconds.
    if opt(p, "spool", true) {
      // Full throttle before anything lights, so liquid engines start
      // spooling at once (it was 0 here, which made the drop worse).
      set tset to 1.
      if prespool() {
        lrow("pad", "liquid engines up to thrust").
        wait until stage:ready.
        stage.
        lrow("pad", "stage: boosters + clamps").
      }
    }
    set tset to 1.
    ensure_thrust(minStage).
    lrow("pad", "liftoff").
  }
  set tset to 1.
  local gearUp is false.

  clearscreen.
  // Climb until the apoapsis reaches the target.
  until ship:apoapsis >= tgtAlt {
    if auto_stage(minStage) { lrow("ascent", "staged to " + stage:number). }
    if not fairingsDone and try_jettison() { lrow("ascent", "fairings"). }
    lrow("ascent").
    if not gearUp and alt:radar > 100 {
      gear off.
      set gearUp to true.
    }
    if not airless and ship:altitude < atm * 0.5 {
      set tset to twr_throttle(maxTwr).
    } else {
      set tset to 1.
    }
    // Ease off as the apoapsis gets close, for accuracy.
    if ship:apoapsis > tgtAlt * 0.95 { set tset to min(tset, 0.25). }
    show(1, "Stage", "ascent").
    show(2, "Pitch", round(pitch_now(), 1)).
    show(3, "Apoapsis", round(ship:apoapsis)).
    show(4, "Throttle", round(tset, 2)).
    wait 0.
  }
  set tset to 0.

  // Coast out of the atmosphere, topping up the apoapsis lost to drag.
  lock steering to ship:srfprograde.
  until ship:altitude > atm {
    if not fairingsDone and try_jettison() { lrow("coast", "fairings"). }
    lrow("coast").
    if ship:apoapsis < tgtAlt * 0.995 { set tset to 0.2. } else { set tset to 0. }
    show(1, "Stage", "coasting").
    show(2, "Altitude", round(ship:altitude)).
    show(3, "Apoapsis", round(ship:apoapsis)).
    wait 0.
  }
  set tset to 0.
  if not try_jettison() and p:haskey("fairingStage") and not airless {
    say("Fairings not dropped yet - they'll go when stage " + (p["fairingStage"] + 1) + " is running").
  }
  unlock steering.
  unlock throttle.

  say("Circularising").
  node_circularise("ap").
  exec_node(true, 0.1, minStage).
  // If the core was still burning above the fairing altitude, the upper
  // stage has taken over by now - drop the fairings.
  try_jettison().
  say("Orbit: " + round(ship:apoapsis) + " x " + round(ship:periapsis)).
}
main().

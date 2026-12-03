// land - powered landing on an airless body (Mun, Minmus...).
// Replaces land_noat, land_noat_spot, landVert and the six *PID.ks scripts.
//
// Options (all optional):
//   lat, lng   target landing spot in degrees. Without them it lands on the
//              nearest flat ground below. With them, the deorbit burn is timed
//              so the periapsis is over the target. Your orbit must pass near
//              it: for a target off the equator, match its latitude with
//              set_inclination first, e.g. "inc" >= abs(lat).
//   pe         deorbit periapsis, m (clears the highest terrain; 10 km on the Mun)
//   maxSlope   flattest acceptable ground, degrees (5)
//   maxH       max horizontal speed when moving to the spot, m/s (30)
//   maxVs      max descent speed, m/s (80)
//   flareH     height above the ground where the fast descent ends, m (5)
//   touchVs    speed for the final drop from flareH to the ground, m/s (2)
//   margin     share of spare thrust used for the descent profile (0.5);
//              lower = slower, more cautious descent
//   minStage   never auto-stage below this (the stage your lander is in!)
//   log        true = write telemetry to 0:/logs/land_<time>.csv when
//              connected, for tuning (false)
//
// Phases: 1 deorbit  2 coast  3 braking burn  4 descent controller  5 touchdown
@lazyglobal off.
parameter p is lex().

local function main {
  if ship:status = "LANDED" or ship:status = "SPLASHED" {
    say("Already landed - skipping").
    return.
  }
  local aimed is p:haskey("lat") and p:haskey("lng").
  local tgt is ship:geoposition.
  if aimed { set tgt to latlng(p["lat"], p["lng"]). }
  local lowAlt is opt(p, "pe", safe_low_alt()).
  local maxSlope is opt(p, "maxSlope", 5).
  local maxH is opt(p, "maxH", 30).
  local maxVs is opt(p, "maxVs", 80).
  local flareH is opt(p, "flareH", 5).
  local touchVs is opt(p, "touchVs", 2).
  local margin is opt(p, "margin", 0.5).
  local minStage is opt(p, "minStage", 0).
  local doLog is opt(p, "log", false).

  // --- 1. Deorbit -----------------------------------------------------------
  if ship:periapsis > lowAlt * 1.2 {
    if aimed {
      local dt is deorbit_time(tgt, lowAlt).
      say("Deorbit timed for target, predicted miss " + round(dt["miss"] / 1000, 1) + " km").
      if dt["miss"] > 20000 {
        say("Big miss: orbit doesn't pass over the target - check inclination").
      }
      local ut is dt["ut"].
      local rad is (positionat(ship, ut) - body:position):mag.
      local aNew is (rad + body:radius + lowAlt) / 2.
      add_node(ut, 0, 0, vis_viva(rad, aNew) - velocityat(ship, ut):orbit:mag).
    } else {
      node_set_apsis("pe", lowAlt).
    }
    exec_node(true, 0.1, minStage).
  }

  // --- 2. Coast towards periapsis -----------------------------------------
  ensure_thrust(minStage).
  local twr is max_accel() / local_g().
  say("Lander TWR here: " + round(twr, 2)).
  if twr < 2 {
    say("Low TWR - braking starts higher, but landing may still fail below ~1.5").
  }
  local brakeTime is ship:groundspeed / max(max_accel(), 0.1).
  warp_to_time(time:seconds + eta:periapsis - brakeTime, 60).

  // --- 3. Braking burn: kill most of the horizontal speed ------------------
  sas off.
  local tset is 0.
  lock throttle to tset.
  lock steering to ship:srfretrograde.
  wait until vang(ship:facing:vector, ship:srfretrograde:vector) < 5.
  if aimed {
    // Start when the stopping distance reaches the target (or we pass it).
    local lastDist is geo_dist(ship:geoposition, tgt).
    local going is true.
    until not going {
      local d is geo_dist(ship:geoposition, tgt).
      local stopDist is ship:groundspeed ^ 2 / (2 * 0.9 * max(max_accel(), 0.1)).
      show(1, "Phase", "waiting to brake").
      show(2, "Distance", round(d)).
      show(3, "Stop dist", round(stopDist)).
      if d <= stopDist + 300 or d > lastDist or alt:radar < 2000 { set going to false. }
      set lastDist to d.
      wait 0.
    }
  } else {
    wait until eta:periapsis <= brakeTime / 2 or alt:radar < 2000.
  }
  say("Braking").
  local lastLog is 0.
  local function log_row {
    parameter phase, h, vsDes, dist, tilt.
    if doLog and time:seconds - lastLog >= 0.5 {
      tlog(round(missiontime, 1) + "," + phase + "," + round(h, 1) + "," + round(alt:radar, 1) + ","
        + round(ship:verticalspeed, 2) + "," + round(vsDes, 2) + "," + round(ship:groundspeed, 2) + ","
        + round(dist, 1) + "," + round(tset, 3) + "," + round(tilt, 1) + ","
        + round(max_accel(), 2) + "," + round(local_g(), 3) + "," + homeconnection:isconnected).
      set lastLog to time:seconds.
    }
  }
  if doLog {
    tlog_start("land", "t,phase,h,radar,vs,vsDes,gs,dist,throttle,tilt,accMax,g,link").
    say("Logging to " + TLOG_NAME, false).
  }
  set tset to 1.
  // Stop braking when the horizontal speed is nearly gone, or hand over to
  // the descent controller early if the fall is getting too fast to stop:
  // vertical stopping distance (with only spare thrust) above half the height.
  local function falling_too_fast {
    if ship:verticalspeed >= 0 { return false. }
    local spare is max(max_accel() - local_g(), 0.1).
    return ship:verticalspeed ^ 2 / (2 * spare) > alt:radar * 0.5.
  }
  until ship:groundspeed < 15 or falling_too_fast() {
    auto_stage(minStage).
    log_row("brake", alt:radar, 0, 0, vang(up:vector, ship:facing:vector)).
    show(1, "Phase", "braking").
    show(2, "Ground speed", round(ship:groundspeed, 1)).
    show(3, "Radar alt", round(alt:radar)).
    wait 0.
  }
  set tset to 0.
  if ship:groundspeed >= 15 { say("Fall getting fast - descent control takes over"). }

  // --- 4. Descent controller ------------------------------------------------
  // Pick flat ground near the aim point (re-checked closer in, when the
  // game has loaded higher-resolution terrain).
  local aim is ship:geoposition.
  if aimed { set aim to tgt. }
  local spot is find_flat_spot(aim, maxSlope).
  local rechecked is false.

  // Vertical: PIDLOOP on vertical speed, output is extra acceleration (m/s^2)
  // on top of gravity. Unlike the old scripts it uses real elapsed time, so
  // a slow loop doesn't upset the derivative term.
  local vpid is pidloop(0.8, 0.05, 0.05, -5, 5).
  local ff is 0.
  local bnd is ship:bounds.
  local steerVec is up:vector.
  lock steering to steerVec.
  local gearDone is false.

  clearscreen.
  until ship:status = "LANDED" or ship:status = "SPLASHED" {
    if auto_stage(minStage) { set bnd to ship:bounds. }
    local h is bnd:bottomaltradar.
    local gl is local_g().
    local accMax is max_accel().
    local upv is up:vector.
    local vh is vxcl(upv, ship:velocity:surface).

    if not gearDone and h < 1000 { gear on. set gearDone to true. }
    if not rechecked and h < 1500 {
      set spot to find_flat_spot(spot, maxSlope, 160, 20).
      set rechecked to true.
    }

    // Horizontal: fly towards the spot, slowing as we get close.
    local off is vxcl(upv, spot:position).
    local dist is off:mag.
    local vhDes is V(0, 0, 0).
    if dist > 1 { set vhDes to off:normalized * min(maxH, dist * 0.15). }

    // Vertical descent profile: the fastest speed we could still cut to touchVs by
    // flareH using part of our spare thrust (a suicide burn with a margin).
    // Below flareH it's a steady drop at touchVs.
    local spare is max(accMax - gl, 0.1).
    local vsDes is -sqrt(touchVs ^ 2 + 2 * margin * spare * max(h - flareH, 0)).
    // Feed-forward: while on the curve the lander must decelerate at a
    // steady margin * spare acceleration, so supply that directly rather
    // than waiting for the PID to notice it's falling behind.
    set ff to 0.
    if vsDes > -maxVs and h > flareH { set ff to margin * spare. }
    set vsDes to max(-maxVs, vsDes).
    // Hold height (or climb) if low and not over the spot yet.
    if dist > 25 {
      if h < 60 { set vsDes to 2. } else if h < 120 { set vsDes to max(vsDes, 0). }
    }
    set vpid:setpoint to vsDes.
    // Let the PID use all the thrust there is, not a fixed +/-5 m/s^2.
    set vpid:maxoutput to max(accMax, 1).
    set vpid:minoutput to -gl.
    local aV is gl + ff + vpid:update(time:seconds, ship:verticalspeed).

    // Total thrust acceleration wanted = vertical + horizontal correction,
    // with the tilt limited (tighter near the ground).
    local aH is (vhDes - vh) * 0.4.
    local maxTilt is 35.
    if h < 30 { set maxTilt to 10. }
    if aV > 0 and aH:mag > aV * tan(maxTilt) { set aH to aH:normalized * aV * tan(maxTilt). }
    local aCmd is upv * max(aV, 0) + aH.
    if aCmd:mag > 0.01 { set steerVec to aCmd. }

    local thr is 0.
    if accMax > 0 { set thr to min(1, aCmd:mag / accMax). }
    // Only push hard once we're pointing roughly the right way.
    set tset to thr * max(0, cos(min(90, vang(ship:facing:vector, steerVec)))).

    show(1, "Phase", "descent").
    show(2, "Height", round(h, 1)).
    show(3, "Vert speed", round(ship:verticalspeed, 1) + " (want " + round(vsDes, 1) + ")").
    show(4, "Ground speed", round(ship:groundspeed, 1)).
    show(5, "To spot", round(dist) + " m").
    show(6, "Throttle", round(tset, 2)).

    log_row("descent", h, vsDes, dist, vang(upv, ship:facing:vector)).
    wait 0.
  }

  // --- 5. Touchdown ---------------------------------------------------------
  set tset to 0.
  set ship:control:pilotmainthrottle to 0.
  lock steering to up.
  wait 5.
  unlock steering.
  unlock throttle.
  sas on.
  if doLog { tlog_flush(). }
  say("Landed " + round(geo_dist(ship:geoposition, spot)) + " m from the chosen spot, slope "
    + round(slope_at(ship:geoposition), 1) + " deg").
}
main().

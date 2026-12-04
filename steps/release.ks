// release - drop a payload (e.g. a comms sat) shortly before apoapsis.
// Options: tag = name tag on the decoupler/docking port holding it (required)
//          before = release this many s before apoapsis (90): gives the
//                   payload time to turn and burn at apoapsis
//          bays = open all service/cargo bays first (false)
//          bayWait = seconds to let the doors finish opening (8)
//          hinge = name tag of a hinge to swing out first, e.g. "hinge1"
//          hingeAngle = angle to swing it to, degrees (75)
//          hold = longest wait for the payload to finish (900 s).
// KSP only lets the active craft use manoeuvre nodes, so a released sat
// makes itself the active craft (take_control), does its burns, then hands
// control back (hand_back). This step waits for that hand-back. If the
// carrier was unloaded meanwhile, its kOS reboots on hand-back and the
// mission carries on from here.
@lazyglobal off.
parameter p.

local tagName is p["tag"].
local before is opt(p, "before", 90).
if ship:partstagged(tagName):length = 0 {
  say("release: nothing tagged '" + tagName + "' - already released?").
} else {
  local apTime is time:seconds + eta:apoapsis.
  if eta:apoapsis < before + 10 {
    say("Too close to apoapsis - waiting for the next one").
    set apTime to apTime + ship:orbit:period.
  }
  warp_to_time(apTime, before).
  sas off.
  lock steering to ship:prograde.
  wait 5.
  if opt(p, "bays", false) {
    local doors is open_bays().
    if doors > 0 {
      say("Opening bay doors: " + doors).
      // The bay only shows as open once the doors have finished moving.
      local t0 is time:seconds.
      wait until bays_open() or time:seconds > t0 + 30.
      wait 2.
    }
    // Never swing out or release into closed doors.
    if not bays_open() {
      say("Bay doesn't look open - open it by hand to continue").
      wait until bays_open().
      wait opt(p, "bayWait", 8).
      say("Bay open - continuing").
    }
  }
  if p:haskey("hinge") {
    say("Swinging " + p["hinge"] + " out").
    move_hinge(p["hinge"], opt(p, "hingeAngle", 75)).
    wait 2.
  }
  say("Releasing " + tagName + ": " + decouple_tagged(tagName) + " decoupler(s)").
  wait 2.
  unlock steering.
  local holdS is opt(p, "hold", 900).
  local t0 is time:seconds.
  say("Waiting for the sat to take control").
  wait until not (kuniverse:activevessel = ship) or time:seconds > t0 + 30.
  if kuniverse:activevessel = ship {
    say("Sat didn't take control - is its kOS running?").
  } else {
    say("Sat is flying - waiting for it to hand back (up to " + holdS + " s)").
    wait until kuniverse:activevessel = ship or time:seconds > t0 + holdS.
    if kuniverse:activevessel = ship { say("Control is back - carrying on"). }
    else { say("No hand-back yet - switch back to the carrier when the sat's done"). }
  }
}

// release - drop a payload (e.g. a comms sat) shortly before apoapsis.
// Options: tag = name tag on the decoupler/docking port holding it (required)
//          before = release this many s before apoapsis (90): gives the
//                   payload time to turn and burn at apoapsis
//          bays = open all service/cargo bays first (false)
//          bayWait = seconds to let the doors finish opening (8)
//          hinge = name tag of a hinge to swing out first, e.g. "hinge1"
//          hingeAngle = angle to swing it to, degrees (75)
//          hold = then wait this long without warping (300), so the
//                 payload finishes its burns while it's still loaded
//                 (KSP stops running a craft once it's ~2.5 km away)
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
  if opt(p, "bays", false) and not bays {
    say("Opening bays").
    open_bays().
    wait opt(p, "bayWait", 8).
  }
  if p:haskey("hinge") {
    say("Swinging " + p["hinge"] + " out").
    move_hinge(p["hinge"], opt(p, "hingeAngle", 75)).
    wait 2.
  }
  say("Releasing " + tagName + ": " + decouple_tagged(tagName) + " decoupler(s)").
  wait 2.
  unlock steering.
  local holdS is opt(p, "hold", 300).
  say("Holding " + holdS + " s while it circularises").
  wait holdS.
}

// chutes - re-entry: drop the service module, ride it down, open parachutes.
//
// Separation before re-entry (pick one, checked in this order):
//   1. Name tag (recommended): in the VAB, right-click the decoupler that
//      joins the capsule/heat shield to the stuff you want to drop, choose
//      "Change Part Name" and enter "reentry". Every part tagged "reentry"
//      is decoupled - staging order doesn't matter.
//      Tag the DECOUPLER, not the heat shield: stock heat shields have their
//      own jettison/decouple button, and firing it would drop the shield.
//   2. "stageTo", n: stage until the stage number is n.
//   3. "stageFirst", true: stage once (the old behaviour).
// Options:
//   tag        name tag to decouple ("reentry")
//   sepAlt     separate below this altitude, m (atmosphere height + 10 km)
//   alt        open chutes below this altitude, m (5000)
//   maxSpeed   ...and below this surface speed, m/s (300)
// FAR swaps stock chutes for RealChuteLite ("RealChuteFAR"), so the deploy
// event is fired on both kinds.
@lazyglobal off.
parameter p is lex().

local sepTag is opt(p, "tag", "reentry").
local sepAlt is opt(p, "sepAlt", body:atm:height + 10000).
local deployAlt is opt(p, "alt", 5000).
local maxSpeed is opt(p, "maxSpeed", 300).

sas off.
lock steering to ship:srfretrograde.

// --- Separation ---------------------------------------------------------------
local tagged is ship:partstagged(sepTag).
local wantSep is tagged:length > 0 or p:haskey("stageTo") or opt(p, "stageFirst", false).
if wantSep {
  if ship:altitude > sepAlt {
    say("Separating below " + round(sepAlt / 1000) + " km").
    wait until ship:altitude < sepAlt.
  }
  if tagged:length > 0 {
    local n is 0.
    for pt in tagged {
      from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
        local m is pt:getmodulebyindex(i).
        for ev in m:alleventnames {
          if ev:tolower:contains("decouple") {
            m:doevent(ev).
            set n to n + 1.
          }
        }
      }
    }
    say("Separated " + n + " part(s) tagged '" + sepTag + "'").
  } else if p:haskey("stageTo") {
    until stage:number <= p["stageTo"] {
      wait until stage:ready.
      stage.
    }
    say("Staged to " + stage:number).
  } else {
    wait until stage:ready.
    stage.
    say("Staged once").
  }
  wait 1.
}

// --- Re-entry and chutes --------------------------------------------------------
wait until ship:altitude < body:atm:height.
say("Entering atmosphere").
wait until ship:altitude < deployAlt and ship:velocity:surface:mag < maxSpeed.
local nChutes is fire_events("ModuleParachute", "deploy") + fire_events("RealChuteFAR", "deploy").
say("Parachutes: " + nChutes + " deployed").
unlock steering.
wait until ship:status = "LANDED" or ship:status = "SPLASHED".
say("Down: " + ship:status).

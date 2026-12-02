// chutes - ride a re-entry down and open the parachutes.
// Options: alt = deploy below this altitude, m (5000)
//          maxSpeed = and below this surface speed, m/s (300)
//          stageFirst = stage once first, e.g. drop a service module (false)
// FAR swaps stock chutes for RealChuteLite ("RealChuteFAR" module), so this
// fires the deploy event on both kinds. UNTESTED against your install.
@lazyglobal off.
parameter p is lex().

local deployAlt is opt(p, "alt", 5000).
local maxSpeed is opt(p, "maxSpeed", 300).
if opt(p, "stageFirst", false) { wait until stage:ready. stage. }

sas off.
lock steering to ship:srfretrograde.
wait until ship:altitude < body:atm:height.
say("Entering atmosphere").
wait until ship:altitude < deployAlt and ship:velocity:surface:mag < maxSpeed.
local n is fire_events("ModuleParachute", "deploy") + fire_events("RealChuteFAR", "deploy").
say("Parachutes: " + n + " deployed").
unlock steering.
wait until ship:status = "LANDED" or ship:status = "SPLASHED".
say("Down: " + ship:status).

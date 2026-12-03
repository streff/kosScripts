// resonant_orbit - put a carrier into a drop orbit for spacing satellites.
// The apoapsis sits at the ring altitude and the period is a fraction of the
// ring's period, so each time the carrier comes back to apoapsis it's moved
// round the ring by the right amount: ratio 0.75 = 4 sats, 90 deg apart.
// Options: alt = ring altitude, m (required)
//          ratio = drop-orbit period / ring period (0.75)
//          minStage (0)
// Burns: raise apoapsis to alt (at periapsis) if needed, then set the
// periapsis (at apoapsis).
@lazyglobal off.
parameter p.

local function main {
  local ringAlt is p["alt"].
  local periodRatio is opt(p, "ratio", 0.75).
  local minStage is opt(p, "minStage", 0).
  local ringR is body:radius + ringAlt.
  local dropA is ringR * periodRatio ^ (2 / 3).
  local dropPe is 2 * dropA - ringR - body:radius.
  local floorAlt is max(body:atm:height, safe_low_alt()).
  say("Drop orbit: " + round(ringAlt / 1000) + " x " + round(dropPe / 1000) + " km").
  if dropPe < floorAlt {
    say("Drop periapsis " + round(dropPe / 1000) + " km is too low - use a higher ring or ratio > 1").
    return.
  }
  if abs(ship:apoapsis - ringAlt) > ringAlt * 0.01 {
    node_set_apsis("ap", ringAlt).
    exec_node(true, 0.1, minStage).
  }
  node_set_apsis("pe", dropPe).
  exec_node(true, 0.05, minStage).
  say("Drop orbit period " + round(ship:orbit:period) + " s (ring "
    + round(2 * constant:pi * sqrt(ringR ^ 3 / body:mu)) + " s)").
}
main().

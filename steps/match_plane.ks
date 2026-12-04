// match_plane - line the orbit up with a target's orbital plane, e.g.
// Minmus (tilted 6 deg from Kerbin's equator) before a hohmann transfer.
// Replaces set_inc_lan for transfers: it matches tilt AND orientation.
// Options: target = a body or vessel orbiting the same parent (required)
//          minStage (0)
@lazyglobal off.
parameter p.

local tgt is p["target"].
local nd is node_match_plane(tgt).
if nd:istype("Boolean") {
  say("Already in " + tgt:name + "'s plane").
} else {
  say("Plane change: " + round(nd:deltav:mag, 1) + " m/s").
  exec_node(true, 0.05, opt(p, "minStage", 0)).
  node_match_plane(tgt, 99).
}

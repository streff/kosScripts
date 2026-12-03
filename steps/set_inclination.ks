// set_inclination - change orbital inclination at the next AN/DN.
// Options: inc in degrees (0)
//          keepDirection (true): keep orbiting the way you already are.
//            Inclination 0 and 180 are both "equatorial", just opposite ways
//            round. If you're in a retrograde orbit (inclination > 90),
//            "inc" is mirrored (0 -> 180, 10 -> 170) so you don't pay for a
//            full reversal. Set false to force the exact inclination.
//          minStage (0)
// It doesn't hold LAN - say if you need that back.
@lazyglobal off.
parameter p is lex().

local newInc is opt(p, "inc", 0).
if opt(p, "keepDirection", true) and obt:inclination > 90 and newInc <= 90 {
  set newInc to 180 - newInc.
  say("Retrograde orbit - aiming for " + newInc + " deg to keep direction", false).
}
if node_set_inclination(newInc):istype("Boolean") {
  say("Inclination already " + round(obt:inclination, 2)).
} else {
  exec_node(true, 0.05, opt(p, "minStage", 0)).
  say("Inclination now " + round(obt:inclination, 2)).
}

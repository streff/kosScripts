// set_inclination - change orbital inclination at the next AN/DN.
// Options: inc in degrees (0), minStage (0)
// Replaces the set_inc_lan usage in the Mun missions (which only ever
// targeted inclination 0). It doesn't hold LAN - say if you need that back.
@lazyglobal off.
parameter p is lex().

local newInc is opt(p, "inc", 0).
if node_set_inclination(newInc):istype("Boolean") {
  say("Inclination already " + round(obt:inclination, 2)).
} else {
  exec_node(true, 0.05, opt(p, "minStage", 0)).
  say("Inclination now " + round(obt:inclination, 2)).
}

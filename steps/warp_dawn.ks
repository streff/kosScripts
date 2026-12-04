// warp_dawn - warp until the craft is in sunlight, so solar panels can
// charge (useful with Kerbalism's power use). Replaces warpDawn.ks.
// Landed: waits for the sun to be "elev" degrees above the horizon.
// In orbit: waits until the craft leaves the planet's shadow.
// Options: elev = sun height for landed craft, degrees (5)
//          extra = keep warping this many seconds after sunrise (0)
@lazyglobal off.
parameter p is lex().

local wait_s is time_to_sunlight(opt(p, "elev", 5)).
if wait_s = 0 {
  say("Already in sunlight").
} else if wait_s < 0 {
  say("warp_dawn: couldn't find a sunrise ahead").
} else {
  say("Sunrise in " + round(wait_s / 60) + " min - warping").
  warp_to_time(time:seconds + wait_s + opt(p, "extra", 0)).
  say("Sun's up").
}

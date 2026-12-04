// deploy - extend solar panels and activate antennas (RemoteTech and stock).
// Options: panels (true), antennas (true),
//          dishTarget = RT dish target name, e.g. "Mission Control" ("")
//          tag = only activate antennas on parts with this name tag, e.g.
//                the carrier's own antenna when sats are still stowed
// Replaces commsDeploy.ks and the solar panel snippets in the old missions.
@lazyglobal off.
parameter p is lex().

if opt(p, "panels", true) { say("Panels: " + deploy_panels() + " extended"). }
if opt(p, "antennas", true) {
  if p:haskey("tag") {
    say("Antennas: " + deploy_antennas_tagged(p["tag"]) + " activated (tag " + p["tag"] + ")").
  } else {
    say("Antennas: " + deploy_antennas(opt(p, "dishTarget", "")) + " activated").
  }
}

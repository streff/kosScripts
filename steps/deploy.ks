// deploy - extend solar panels and activate antennas (RemoteTech and stock).
// Options: panels (true), antennas (true),
//          dishTarget = RT dish target name, e.g. "Mission Control" ("")
// Replaces commsDeploy.ks and the solar panel snippets in the old missions.
@lazyglobal off.
parameter p is lex().

if opt(p, "panels", true) { say("Panels: " + deploy_panels() + " extended"). }
if opt(p, "antennas", true) {
  say("Antennas: " + deploy_antennas(opt(p, "dishTarget", "")) + " activated").
}

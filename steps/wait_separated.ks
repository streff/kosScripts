// wait_separated - for a payload's own kOS part: wait until it has been
// released from its carrier. Every kOS part boots at launch, so a sat's
// mission starts with this step and sits here for the whole ride up.
// Released = this craft has no other kOS part on it any more.
// Options: carrier = name tag of the carrier's kOS part, to wait for that
//                    specific part to be gone instead
@lazyglobal off.
parameter p is lex().

local function attached {
  if p:haskey("carrier") { return ship:partstagged(p["carrier"]):length > 0. }
  return ship:modulesnamed("kOSProcessor"):length > 1.
}
if attached() {
  say("Riding on the carrier - waiting for release", false).
  wait until not attached().
  wait 2.
}
say("Released - flying solo as " + ship:name).

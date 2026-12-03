// wait_separated - for a payload's own kOS part: wait until it has been
// released from its carrier. Every kOS part boots at launch, so a sat's
// mission starts with this step and sits here for the whole ride up.
// Options: carrier = the name tag of the carrier's kOS part (required),
//                    i.e. the carrier's mission name
@lazyglobal off.
parameter p.

local carrierTag is p["carrier"].
if ship:partstagged(carrierTag):length > 0 {
  say("Riding on the carrier - waiting for release", false).
  wait until ship:partstagged(carrierTag):length = 0.
  wait 2.
}
say("Released - flying solo as " + ship:name).

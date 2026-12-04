// hand_back - make the carrier the active vessel again, so it can carry on
// with its mission. Uses the carrier name saved by wait_separated.
// Options: to = vessel name to switch to (overrides the saved one)
@lazyglobal off.
parameter p is lex().

local carrierName is "".
if exists("1:/carrier.json") { set carrierName to readjson("1:/carrier.json")["carrier"]. }
set carrierName to opt(p, "to", carrierName).
if carrierName = "" {
  say("hand_back: don't know the carrier's name - switch back by hand").
} else {
  local cv is vessel(carrierName).
  say("Handing control back to " + carrierName).
  wait 2.
  set kuniverse:activevessel to cv.
}

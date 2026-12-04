// ignite - switch on every engine on this craft directly, without staging.
// For released payloads (e.g. comms sats) whose engine sits in a later stage:
// KSP only stages the active craft, so a just-released sat can't stage
// itself. Only use this once the craft is on its own.
@lazyglobal off.
parameter p is lex().

local n is 0.
for e in ship:engines {
  if not e:ignition {
    e:activate().
    set n to n + 1.
  }
}
wait 0.5.
say("Engines switched on: " + n + ", thrust " + round(usable_thrust(), 1) + " kN").

// take_control - make this craft the active vessel. KSP only lets the active
// craft use manoeuvre nodes, so a released sat does this before its burns.
@lazyglobal off.
parameter p is lex().

if not (kuniverse:activevessel = ship) {
  set kuniverse:activevessel to ship.
  local t0 is time:seconds.
  wait until kuniverse:activevessel = ship or time:seconds > t0 + 15.
}
wait 1.
say(ship:name + " is now the active craft").

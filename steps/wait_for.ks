// wait_for - pause the mission until something happens.
// Options (one of):
//   lights = true   wait until you toggle the lights (old kOrbit EVA pause)
//   ag = 1..10      wait until you press that action group
//   seconds = n     wait n seconds (no warp)
//   message         shown while waiting
@lazyglobal off.
parameter p.

say(opt(p, "message", "Waiting...")).
if p:haskey("lights") {
  local start is lights.
  wait until lights <> start.
} else if p:haskey("ag") {
  local agNum is p["ag"].
  local function ag_state {
    if agNum = 1 { return ag1. } if agNum = 2 { return ag2. }
    if agNum = 3 { return ag3. } if agNum = 4 { return ag4. }
    if agNum = 5 { return ag5. } if agNum = 6 { return ag6. }
    if agNum = 7 { return ag7. } if agNum = 8 { return ag8. }
    if agNum = 9 { return ag9. } return ag10.
  }
  local start is ag_state().
  wait until ag_state() <> start.
} else if p:haskey("seconds") {
  wait p["seconds"].
}
say("Continuing").

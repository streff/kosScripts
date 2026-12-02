// lib_util - small helpers used everywhere: options, maths, messages.
@lazyglobal off.

// Read an option from a step's lexicon, falling back to a default.
global function opt {
  parameter p, key, def.
  if p:haskey(key) { return p[key]. }
  return def.
}

// Wrap an angle into 0..360 (kOS MOD keeps the sign of negative numbers).
global function wrap360 {
  parameter a.
  return mod(mod(a, 360) + 360, 360).
}

// Mission-time stamped message to the terminal and the HUD.
global function say {
  parameter msg, hud is true.
  print "T+" + round(missiontime) + " " + msg.
  if hud { hudtext(msg, 4, 2, 18, white, false). }
}

// Print "label: value" on a fixed terminal row, padded to clear old text.
global function show {
  parameter row, label, val.
  local txt is label + ": " + val.
  print txt:padright(terminal:width - 1) at (0, row).
}

// Local gravitational acceleration at the current altitude.
global function local_g {
  return body:mu / (body:radius + ship:altitude) ^ 2.
}

// Run every event on every module called modName whose name contains txt.
// Returns how many events were fired. Event names differ between mods and
// KSP versions, so matching on part of the name is more robust.
global function fire_events {
  parameter modName, txt.
  local n is 0.
  for m in ship:modulesnamed(modName) {
    for ev in m:alleventnames {
      if ev:tolower:contains(txt:tolower) {
        m:doevent(ev).
        set n to n + 1.
      }
    }
  }
  return n.
}

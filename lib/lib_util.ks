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

// Turn a part-module field value into a number. Fields are the right-click
// menu values, which can come back as text such as "74.9°".
// Returns def if there's no number in it.
global function to_number {
  parameter x, def is -9999.
  if x:istype("Scalar") { return x. }
  local txt is "" + x.
  local digits is "".
  for ch in txt { if "0123456789.-":contains(ch) { set digits to digits + ch. } }
  return digits:tonumber(def).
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

// Run every event on every module called modName whose name STARTS with
// txt (case ignored). Starts-with, not contains: "deactivate" contains
// "activate", and matching that switched already-on antennas off.
// Returns how many events were fired.
global function fire_events {
  parameter modName, txt.
  local n is 0.
  for m in ship:modulesnamed(modName) {
    for ev in m:alleventnames {
      if ev:tolower:startswith(txt:tolower) {
        m:doevent(ev).
        set n to n + 1.
      }
    }
  }
  return n.
}

// --- Telemetry log ----------------------------------------------------------
// Writes CSV lines straight to the Archive (0:/logs/) while there's a link to
// KSC, so the data survives a crash. Without a link it writes to the ship's
// disk (1:/logs/) instead, and tlog_flush() copies that across later.
global TLOG_NAME is "".

global function tlog_start {
  parameter name, header.
  // Name it after the game clock. Reverting a flight puts the clock back,
  // so if that name is taken add a number rather than appending to it.
  local base is name + "_" + round(time:seconds).
  set TLOG_NAME to base + ".csv".
  // Only look at the Archive (0:) with a link to KSC: without one, even
  // checking whether a file exists there is an error under RemoteTech.
  local function taken {
    if exists("1:/logs/" + TLOG_NAME) { return true. }
    if homeconnection:isconnected {
      if exists("0:/logs/" + TLOG_NAME) { return true. }
    }
    return false.
  }
  local n is 2.
  until not taken() {
    set TLOG_NAME to base + "_" + n + ".csv".
    set n to n + 1.
  }
  if not exists("1:/logs") { createdir("1:/logs"). }
  tlog(header).
}

global function tlog {
  parameter line.
  if TLOG_NAME = "" { return. }
  if homeconnection:isconnected {
    log line to "0:/logs/" + TLOG_NAME.
  } else if core:volume:freespace > 2000 {
    log line to "1:/logs/" + TLOG_NAME.
  }
}

global function tlog_flush {
  if TLOG_NAME <> "" and homeconnection:isconnected and exists("1:/logs/" + TLOG_NAME) {
    copypath("1:/logs/" + TLOG_NAME, "0:/logs/" + TLOG_NAME + ".offline").
    deletepath("1:/logs/" + TLOG_NAME).
  }
}

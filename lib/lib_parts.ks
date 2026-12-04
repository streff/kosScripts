// lib_parts - antennas, panels, fairings and science.
// Your install runs RemoteTech and Kerbalism, which replace some stock part
// modules, so each function tries the mod's module and the stock one.
// Matching is on part of the event name, because the names vary by version.
// UNTESTED against your install - check the counts these return in game.
@lazyglobal off.

// Extend solar panels. Returns the number of events fired.
global function deploy_panels {
  return fire_events("ModuleDeployableSolarPanel", "extend").
}

// Activate antennas. RemoteTech antennas use ModuleRTAntenna.
// dishTarget: target for RT dishes - a body name ("Mun", "Kerbin"), a vessel
// name, "Mission Control" or "Active Vessel". Only dishes have a target
// field; omnis are skipped. UNTESTED: if kOS rejects the name, set the target
// by hand in the dish's right-click menu and tell me what it shows.
global function deploy_antennas {
  parameter dishTarget is "".
  local n is fire_events("ModuleRTAntenna", "activate").
  set n to n + fire_events("ModuleDeployableAntenna", "extend").
  if dishTarget <> "" {
    local dishes is 0.
    for m in ship:modulesnamed("ModuleRTAntenna") {
      for f in m:allfieldnames {
        if f:tolower:contains("target") {
          m:setfield(f, dishTarget).
          set dishes to dishes + 1.
        }
      }
    }
    say("Dishes aimed at " + dishTarget + ": " + dishes, false).
  }
  return n.
}

// Open cargo and service bays (Mk3 CRG-50 etc.). Looks at parts tagged
// "bay" if there are any, otherwise every part with a cargo bay module, and
// presses any button with "open" in its name (it only exists while the bay
// is closed, so this never closes one). If nothing is found it tries the
// BAYS action group and prints the bay's buttons so the match can be fixed.
// Returns the number of buttons pressed.
global function open_bays {
  if bays_open() { return 0. }
  local bayParts is ship:partstagged("bay").
  if bayParts:length = 0 {
    for pt in ship:parts { if pt:hasmodule("ModuleCargoBay") { bayParts:add(pt). } }
  }
  local n is 0.
  for pt in bayParts {
    from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
      local m is pt:getmodulebyindex(i).
      for ev in m:alleventnames {
        if ev:tolower:contains("open") {
          m:doevent(ev).
          set n to n + 1.
        }
      }
    }
  }
  if n = 0 {
    bays on.
    say("No bay 'open' button found (" + bayParts:length + " bay parts) - tried BAYS").
    for pt in bayParts {
      print "  " + pt:title + ":".
      from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
        local m is pt:getmodulebyindex(i).
        print "    " + m:name + " events " + m:alleventnames + " actions " + m:allactionnames.
      }
    }
  }
  return n.
}

// True if every bay part shows a "close" button, i.e. its doors are open.
global function bays_open {
  local bayParts is ship:partstagged("bay").
  if bayParts:length = 0 {
    for pt in ship:parts { if pt:hasmodule("ModuleCargoBay") { bayParts:add(pt). } }
  }
  if bayParts:length = 0 { return true. }
  local allOpen is true.
  for pt in bayParts {
    // Open = it offers "close", or at least no longer offers "open".
    local hasOpen is false.
    local hasClose is false.
    from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
      for ev in pt:getmodulebyindex(i):alleventnames {
        if ev:tolower:contains("close") { set hasClose to true. }
        if ev:tolower:contains("open") { set hasOpen to true. }
      }
    }
    local thisOpen is hasClose or not hasOpen.
    if not thisOpen { set allOpen to false. }
  }
  return allOpen.
}

// Fire the decouple event on every part with this name tag (decouplers,
// stack separators, docking ports). Returns how many events fired.
global function decouple_tagged {
  parameter tagName.
  local n is 0.
  for pt in ship:partstagged(tagName) {
    from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
      local m is pt:getmodulebyindex(i).
      for ev in m:alleventnames {
        if ev:tolower:contains("decouple") {
          m:doevent(ev).
          set n to n + 1.
        }
      }
    }
  }
  return n.
}

// Jettison fairings: stock procedural ones and Simple Adjustable Fairings
// (used by your KW Rocketry fairings).
global function deploy_fairings {
  return fire_events("ModuleProceduralFairing", "deploy")
    + fire_events("ModuleSimpleAdjustableFairing", "deploy").
}

// Activate antennas only on parts with this name tag (e.g. the carrier's
// own antenna, leaving the sats' antennas stowed in their bays).
global function deploy_antennas_tagged {
  parameter tagName.
  local n is 0.
  for pt in ship:partstagged(tagName) {
    from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
      local m is pt:getmodulebyindex(i).
      if m:name = "ModuleRTAntenna" or m:name = "ModuleDeployableAntenna" {
        for ev in m:alleventnames {
          if ev:tolower:startswith("activate") or ev:tolower:startswith("extend") {
            m:doevent(ev).
            set n to n + 1.
          }
        }
      }
    }
  }
  return n.
}

// Swing Breaking Ground hinges with this name tag to an angle (degrees) and
// wait until they get there (or timeout s). Unlocks the hinge and engages
// its motor first. Field names are matched loosely because they're the
// right-click menu labels. UNTESTED: if it doesn't move, send me what the
// hinge's right-click menu shows.
global function move_hinge {
  parameter tagName, angle, timeout is 30.
  local hinges is list().
  for pt in ship:partstagged(tagName) {
    if pt:hasmodule("ModuleRoboticServoHinge") {
      local m is pt:getmodule("ModuleRoboticServoHinge").
      for f in m:allfieldnames {
        local lf is f:tolower.
        if lf = "locked" { m:setfield(f, false). }
        if lf = "motor" { m:setfield(f, true). }
        if lf:contains("target angle") { m:setfield(f, angle). }
      }
      hinges:add(m).
    }
  }
  if hinges:length = 0 {
    say("move_hinge: no hinge tagged '" + tagName + "'").
    return false.
  }
  // Done when every hinge's angle has stopped changing (or matches the
  // target). A hinge can stop short of / past the target - e.g. it reports
  // 90 when asked for 75 - so waiting for the exact number isn't reliable.
  local function angles {
    local res is list().
    for m in hinges {
      for f in m:allfieldnames {
        if f:tolower:contains("current angle") { res:add(to_number(m:getfield(f))). }
      }
    }
    return res.
  }
  local deadline is time:seconds + timeout.
  local earliest is time:seconds + 2.
  local arrived is false.
  local last is angles().
  local steady is 0.
  until arrived or time:seconds > deadline {
    wait 0.5.
    local now is angles().
    local moving is false.
    local atTarget is true.
    from { local i is 0. } until i >= now:length step { set i to i + 1. } do {
      if abs(now[i] - last[i]) > 0.2 { set moving to true. }
      if abs(now[i] - angle) > 2 { set atTarget to false. }
    }
    if moving { set steady to 0. } else { set steady to steady + 1. }
    if time:seconds > earliest and (atTarget or steady >= 3) { set arrived to true. }
    set last to now.
  }
  // (The hinge's reported angle doesn't always match where it visibly
  // stops - it read 90 at a 70 deg limit - so it isn't printed.)
  if arrived { say("Hinge " + tagName + " has stopped moving", false). }
  if not arrived {
    say("Hinge " + tagName + " didn't report reaching " + angle + " - carrying on", false).
    // Show what the hinge does report, so the check can be fixed.
    for m in hinges {
      for f in m:allfieldnames { print "  " + f + " = " + m:getfield(f). }
    }
  }
  return arrived.
}

// Start (or stop) science experiments.
// Kerbalism: each experiment is an "Experiment" module started with an
// ACTION called "start: <name>" (its events are blank). A part can carry
// several Experiment modules - the HECS2 has seven - so modules are walked by
// index, because getmodule() only ever returns the first one.
// Stock ModuleScienceExperiment parts left in your install are the surface
// scanning arms (only useful next to a surface feature, so skipped) and the
// soil sampler, which is only run when landed.
//   mode:   "start" or "stop"
//   filter: only experiments whose name contains this text ("" = all)
// Returns the number of experiments started/stopped.
global function run_science {
  parameter mode is "start", filter is "".
  local n is 0.
  local landed is ship:status = "LANDED" or ship:status = "SPLASHED".
  for pt in ship:parts {
    from { local i is 0. } until i >= pt:modules:length step { set i to i + 1. } do {
      local m is pt:getmodulebyindex(i).
      if m:name = "Experiment" {
        for act in m:allactionnames {
          if act:startswith(mode + ":") and act:contains(filter) {
            m:doaction(act, true).
            set n to n + 1.
          }
        }
      } else if m:name = "ModuleScienceExperiment" and mode = "start" and landed {
        if m:hasaction("take sample") and not m:hasdata {
          m:deploy().
          set n to n + 1.
        }
      }
    }
  }
  return n.
}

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
// dishTarget: optional name for RT dishes, e.g. "Mission Control" or "Kerbin".
global function deploy_antennas {
  parameter dishTarget is "".
  local n is fire_events("ModuleRTAntenna", "activate").
  set n to n + fire_events("ModuleDeployableAntenna", "extend").
  if dishTarget <> "" {
    for m in ship:modulesnamed("ModuleRTAntenna") {
      if m:hasfield("target") { m:setfield("target", dishTarget). }
    }
  }
  return n.
}

// Jettison stock procedural fairings.
global function deploy_fairings {
  return fire_events("ModuleProceduralFairing", "deploy").
}

// Start every science experiment we can.
// Stock: ModuleScienceExperiment:DEPLOY. Kerbalism: its "Experiment" module,
// whose PAW button is a "start" event.
global function run_science {
  local n is 0.
  for m in ship:modulesnamed("ModuleScienceExperiment") {
    if not m:inoperable and not m:hasdata {
      m:deploy().
      set n to n + 1.
    }
  }
  set n to n + fire_events("Experiment", "start").
  return n.
}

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

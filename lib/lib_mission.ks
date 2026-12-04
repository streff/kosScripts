// lib_mission - the mission runner.
//
// A mission is a file in missions/ that sets a global list called MISSION.
// Each entry is a lexicon describing one step:
//   lex("step", "launch", "alt", 80000)        built-in step: steps/launch.ks
//   lex("step", "custom/plant_flag")           your own step: custom/plant_flag.ks
//   lex("do", { parameter p. lights on. }, "label", "Lights")   inline code
// Each step file receives the whole lexicon as its single parameter.
//
// Progress is saved to 1:/mission_state.json after every step, so after a
// reboot (scene change, power loss, switching to the craft) the mission
// resumes at the step that was running. When it finishes, the file is kept
// with a "done" flag, so the craft then boots and does nothing.
@lazyglobal off.

global MISSION_STATE is "1:/mission_state.json".

// Load every library. KOS_ROOT is "1:/" (files copied to the ship) or "0:/".
global function load_libs {
  for lib in list("lib_util", "lib_engine", "lib_warp", "lib_node", "lib_orbit", "lib_parts", "lib_land", "lib_planet") {
    runoncepath(KOS_ROOT + "lib/" + lib).
  }
}
load_libs().

// Path of a step's file, without extension (custom steps include their
// folder). Running without the extension lets kOS pick up the compiled .ksm
// copy on the ship or the .ks source on the Archive.
global function step_file {
  parameter st.
  local name is st["step"].
  if name:contains("/") { return name. }
  return "steps/" + name.
}

global function make_parent_dir {
  parameter f.
  local slash is f:findlast("/").
  if slash > 0 {
    local d is f:substring(0, slash).
    if not exists(d) { createdir(d). }
  }
}

global function step_label {
  parameter st.
  if st:haskey("label") { return st["label"]. }
  if st:haskey("step") { return st["step"]. }
  return "inline step".
}

// Compile the libraries, the mission file and the step files it uses on the
// Archive (0:/build/, which strips comments), then copy the compiled files to
// the ship so the mission keeps running out of contact (RemoteTech makes the
// Archive unreachable without a link to KSC).
// Returns false if they don't fit; the mission can still run from the
// Archive while connected.
global function install_mission {
  parameter name, profile.
  local files is list("lib/lib_mission", "lib/lib_util", "lib/lib_engine",
    "lib/lib_warp", "lib/lib_node", "lib/lib_orbit", "lib/lib_parts", "lib/lib_land", "lib/lib_planet",
    "missions/" + name).
  for st in profile {
    if st:haskey("step") {
      local f is step_file(st).
      if not files:contains(f) { files:add(f). }
    }
  }
  local needed is 0.
  for f in files {
    // Each kOS part builds in its own folder: on a carrier with sats, all
    // the kOS parts boot and install at the same moment.
    local build is "0:/build/" + core:part:uid + "/" + f + ".ksm".
    make_parent_dir(build).
    compile "0:/" + f + ".ks" to build.
    set needed to needed + open(build):size.
  }
  local free is core:volume:freespace.
  say("Install needs " + needed + " bytes, " + free + " free", false).
  if needed > free {
    say("Not enough disk space on the kOS part - running from the Archive").
    say("The mission will pause whenever there's no link to KSC.", false).
    say("Tip: pick a bigger disk on the kOS part in the VAB", false).
    return false.
  }
  for f in files {
    make_parent_dir("1:/" + f).
    copypath("0:/build/" + core:part:uid + "/" + f + ".ksm", "1:/" + f + ".ksm").
  }
  return true.
}

// Run the steps, resuming from saved progress if there is any.
global function run_mission {
  parameter name, profile, fromStep is -1.
  local idx is 0.
  if fromStep >= 0 {
    set idx to fromStep.
  } else if exists(MISSION_STATE) {
    local saved is readjson(MISSION_STATE).
    if saved["name"] = name {
      set idx to saved["step"].
      // A finished mission stays finished: switching to the craft reboots
      // its kOS part, and it mustn't fly the mission again.
      if saved:haskey("done") and saved["done"] {
        say("Mission " + name + " already complete - nothing to do", false).
        local quoteMark is char(34).
        say("To fly it again: runpath(" + quoteMark + "0:/run" + quoteMark + ", " + quoteMark + name + quoteMark + ", 1).", false).
        return.
      }
    }
  }
  if idx > 0 and idx < profile:length { say("Resuming " + name + " at step " + (idx + 1)). }

  until idx >= profile:length {
    local st is profile[idx].
    say("Step " + (idx + 1) + "/" + profile:length + ": " + step_label(st)).
    writejson(lex("name", name, "step", idx), MISSION_STATE).
    if st:haskey("do") {
      st["do"]:call(st).
    } else {
      if KOS_ROOT = "0:/" and not homeconnection:isconnected {
        // Running from the Archive and RemoteTech has no link: wait rather
        // than crash. Progress is saved, so you can also reboot later.
        say("No link to KSC - can't load " + step_label(st) + ". Waiting...").
        say("Extend an antenna by hand if none is active", false).
        wait until homeconnection:isconnected.
      }
      runpath(KOS_ROOT + step_file(st), st).
    }
    set idx to idx + 1.
  }
  // Keep a "complete" marker rather than deleting the progress file.
  writejson(lex("name", name, "step", profile:length, "done", true), MISSION_STATE).
  unlock steering.
  unlock throttle.
  set ship:control:pilotmainthrottle to 0.
  say("Mission " + name + " complete - this craft is yours now").
}

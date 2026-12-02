// streff_boot - boot file for mission-planner craft.
//
// In the VAB: pick "streff_boot.ks" as the kOS part's boot file, and set the
// kOS part's name tag to the mission name, e.g. "mun_survey" to fly
// missions/mun_survey.ks.
//
// On the pad (connected to KSC) it copies everything the mission needs to the
// ship, then runs it. After a reboot it resumes from the saved step, from the
// local copy, so it works without a RemoteTech connection.
@lazyglobal off.

wait until ship:unpacked.
wait 1.
core:part:getmodule("kOSProcessor"):doevent("Open Terminal").
clearscreen.

local missionName is core:part:tag.
if missionName = "" {
  print "No mission set: give the kOS part a name tag in the VAB".
  print "matching a file in 0:/missions/, then reboot.".
} else {
  local localCopy is "1:/missions/" + missionName + ".ksm".
  local connected is homeconnection:isconnected.
  // Mission not started yet + connected = take a fresh copy from the Archive,
  // so edits you've made on 0: are picked up. Otherwise use the local copy.
  local notStarted is not exists("1:/mission_state.json").
  global KOS_ROOT is "0:/".
  if exists(localCopy) and not (connected and notStarted) {
    set KOS_ROOT to "1:/".
  } else if not connected {
    print "No local copy of " + missionName + " and no connection to KSC.".
  }

  if KOS_ROOT = "1:/" or connected {
    runoncepath(KOS_ROOT + "lib/lib_mission").
    runpath(KOS_ROOT + "missions/" + missionName).
    if KOS_ROOT = "0:/" and install_mission(missionName, MISSION) {
      set KOS_ROOT to "1:/".
      say("Mission files copied to the ship", false).
    }
    run_mission(missionName, MISSION).
  }
}

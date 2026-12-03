// run - start a mission by hand from the terminal, without the boot file.
//   runpath("0:/run", "mun_survey").        run, resuming saved progress
//   runpath("0:/run", "mun_survey", 3).     start at step 3 (counting from 1)
//   runpath("0:/run", "mun_survey", 1).     start again from the beginning
// Needs a connection to KSC to start. Like the boot file, it compiles and
// copies the mission to the ship first, so it keeps running out of contact.
@lazyglobal off.
parameter missionName, fromStep is 0.

global KOS_ROOT is "0:/".
runoncepath("0:/lib/lib_mission").
runpath("0:/missions/" + missionName).
if install_mission(missionName, MISSION) {
  set KOS_ROOT to "1:/".
  say("Mission files copied to the ship", false).
}
run_mission(missionName, MISSION, fromStep - 1).

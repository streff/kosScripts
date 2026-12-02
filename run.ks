// run - start a mission by hand from the terminal, without the boot file.
//   runpath("0:/run", "mun_survey").        run, resuming saved progress
//   runpath("0:/run", "mun_survey", 3).     start at step 3 (counting from 1)
//   runpath("0:/run", "mun_survey", 1).     start again from the beginning
// Runs straight from the Archive, so it needs a connection to KSC.
@lazyglobal off.
parameter missionName, fromStep is 0.

global KOS_ROOT is "0:/".
runoncepath("0:/lib/lib_mission").
runpath("0:/missions/" + missionName).
run_mission(missionName, MISSION, fromStep - 1).

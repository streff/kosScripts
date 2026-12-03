// science_test - start (or stop) every experiment on this craft and report.
//   runpath("0:/tests/science_test").
//   runpath("0:/tests/science_test", "stop").
@lazyglobal off.
parameter mode is "start".
runoncepath("0:/lib/lib_util").
runoncepath("0:/lib/lib_parts").
print "Experiments " + mode + ": " + run_science(mode).

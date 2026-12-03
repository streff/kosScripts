// mun_land - fly to the Mun, land, run science.
// Also tests the hohmann periapsis aiming: watch for the "Planned Mun Pe" and
// "Encounter" lines, and how much the capture step has to burn.
//
// IMPORTANT: set minStage on the land step to the stage number your lander
// is in (shown in the staging list), so it can drop the transfer stage but
// never stage away the lander's own engine or legs.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 100000),
  lex("step", "deploy"),
  lex("step", "set_inclination", "inc", 0),
  lex("step", "hohmann", "target", Mun, "pe", 30000),
  lex("step", "capture", "body", Mun, "pe", 30000),
  lex("step", "set_inclination", "inc", 0, "label", "Equatorial at the Mun"),
  // No lat/lng: land on the nearest flat ground. To aim for a spot, add e.g.
  // "lat", 0.5, "lng", 23.0 (keep lat near 0 while the orbit is equatorial).
  lex("step", "land", "minStage", 1, "log", true),
  lex("step", "science")
).

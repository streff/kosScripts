// _template - copy this to missions/<name>.ks and set the kOS part's name
// tag to <name>. Each step is a lexicon: "step" names a file in steps/
// (or custom/ if you include the folder), the other keys are its options -
// see the comment at the top of each step file.
@lazyglobal off.

global MISSION is list(
  lex("step", "launch", "alt", 80000, "heading", 90),
  lex("step", "deploy"),

  // Your own step file: custom/example.ks
  lex("step", "custom/example", "message", "Hello from a custom step"),

  // Small one-off actions can go inline as an anonymous function.
  lex("do", { parameter p. lights on. }, "label", "Lights on"),

  lex("step", "hohmann", "target", Minmus),
  lex("step", "capture", "body", Minmus, "pe", 20000),
  lex("step", "science")
).

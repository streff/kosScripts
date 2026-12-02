// science - run every available experiment (stock and Kerbalism).
// Options: none
@lazyglobal off.
parameter p is lex().

say("Science: " + run_science() + " experiments started").
wait 5.

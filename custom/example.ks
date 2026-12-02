// example - a custom step. Copy this pattern for your own steps.
// The runner passes the step's lexicon as p; read options with opt().
// All the library functions (exec_node, warp_to_time, say...) are loaded.
@lazyglobal off.
parameter p is lex().

say(opt(p, "message", "Custom step running")).

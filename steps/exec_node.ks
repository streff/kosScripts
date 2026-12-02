// exec_node - fly every manoeuvre node currently planned (yours or a script's).
// Options: warp (true), minStage (0)
// Replaces donode.ks.
@lazyglobal off.
parameter p is lex().

exec_all_nodes(opt(p, "warp", true), opt(p, "minStage", 0)).

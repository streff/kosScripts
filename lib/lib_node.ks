// lib_node - creating and executing manoeuvre nodes.
// exec_node() replaces the old donode.ks. Fixes from the old version:
//  - no divide-by-zero when no engine is lit yet (stages to light one)
//  - stops on overshoot (dot product with the original burn vector)
//  - checks a node exists, waits a tick per loop, warps then aligns
@lazyglobal off.

// Add a node at universal time ut with the given components (m/s).
global function add_node {
  parameter ut, rad, nrm, pro.
  local n is node(ut, rad, nrm, pro).
  add n.
  wait 0.
  return n.
}

// Execute the next manoeuvre node.
//   autoWarp: warp to shortly before the burn
//   tol:      stop when remaining dv is below this (m/s)
//   minStage: auto_stage never goes below this stage number
//   keep:     leave the node in place afterwards (default removes it)
global function exec_node {
  parameter autoWarp is true, tol is 0.1, minStage is 0, keep is false.
  if not hasnode { say("exec_node: no node to execute"). return false. }
  local nd is nextnode.

  if not ensure_thrust(minStage) { say("exec_node: no engines available"). return false. }

  local dv0 is nd:deltav.
  local bt is burn_time(dv0:mag).
  local lead is burn_time(dv0:mag / 2).
  say("Node: " + round(dv0:mag, 1) + " m/s, burn " + round(bt, 1) + " s").

  sas off.
  local tset is 0.
  lock throttle to tset.
  lock steering to nd:deltav.

  // Align first (steering can't act during on-rails warp), then warp.
  local alignBy is time:seconds + 60.
  wait until vang(ship:facing:vector, nd:deltav) < 2 or time:seconds > alignBy.
  if autoWarp { warp_to_time(time:seconds + nd:eta - lead, 20). }
  wait until nd:eta <= lead.

  local done is false.
  local holding is false.
  until done {
    auto_stage(minStage).
    local acc is max_accel().
    if acc > 0 { set tset to min(nd:deltav:mag / acc, 1). }

    if vdot(dv0, nd:deltav) < 0 {
      say("Node overshoot - stopping").
      set done to true.
    } else if nd:deltav:mag < tol {
      set done to true.
    } else if nd:deltav:mag < 1 and not holding {
      // Node vector wanders when nearly done; hold a fixed direction.
      lock steering to dv0.
      set holding to true.
    }
    if ship:availablethrust = 0 and stage:number <= minStage {
      say("exec_node: out of thrust with " + round(nd:deltav:mag, 1) + " m/s left").
      set done to true.
    }
    wait 0.
  }

  set tset to 0.
  unlock steering.
  unlock throttle.
  set ship:control:pilotmainthrottle to 0.
  say("Burn done, " + round(nd:deltav:mag, 2) + " m/s left").
  if not keep { remove nd. }
  return true.
}

// Execute every node in the flight plan, in order.
global function exec_all_nodes {
  parameter autoWarp is true, minStage is 0.
  local ok is true.
  until not hasnode or not ok {
    set ok to exec_node(autoWarp, 0.1, minStage).
    wait 1.
  }
  return ok.
}

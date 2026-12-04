# kosScripts refresh plan

Target: KSP 1.12.4, kOS 1.5.1.0, with RemoteTech 1.9.12, Kerbalism 3.25 and
FAR 0.16.1.2 (checked from GameData, Dec 2026). MechJeb and Infernal Robotics
are no longer installed.

## What this install changes

- **RemoteTech**: the Archive (`0:`) is only reachable with a link to KSC, so
  missions are compiled and copied to the ship before launch (`boot/streff_boot.ks`).
- **Kerbalism**: replaces most stock science modules, so the old
  `ModuleScienceExperiment:DEPLOY` code won't find much. `lib_parts` tries both.
- **FAR**: harsher aerodynamics. Launch profiles may need a gentler turn.
- **Disk space**: libraries + a mission are about 25 KB of source. The KR-2042
  has 5,000 bytes and the CX-4181 10,000; the CompoMax radial has 60,000.
  Install compiles to `.ksm`, which strips comments, and falls back to running
  from the Archive if it still doesn't fit. Bigger disk options can be picked
  on the part in the VAB.

## Problems found in the 2017 scripts

| Problem | Where | Fix |
|---|---|---|
| `copy X from 0.` / `rename` (deprecated) | 9 mission scripts | `copypath`, compiled install |
| `rename grazehome to boot` (boot files now live in `boot/`) | mission scripts | `boot/streff_boot.ks` |
| `eng:flameout = "True"` compares a boolean to a string | 10 files | `lib_engine` |
| `MU / (ALT + R^2)` should be `MU / (ALT + R)^2` | launch, circ_ap, land_noat_spot | `local_g()` |
| `flamecheck` / `getThrust` copied into 10 files | everywhere | `lib_engine` |
| Every variable global (`g`, `e`, `r`, `dt`...) | everywhere | `@lazyglobal off`, locals |
| `WARPTO` doesn't wait | most missions | `lib_warp` |
| `ascentthrottle1.` undefined: crash at 85-90% of target Ap | launch.ks | new `steps/launch` |
| Divide by zero with no lit engine; no overshoot stop; no node check | donode.ks | `exec_node()` |
| `NODE()` given an ETA where it expects UT | set_inc_lan.ks | `node_set_inclination()` |
| `pi` undefined, `warpfor` script missing | warpDawn.ks | Phase 4 |
| 6 PID scripts `run` (recompiled) every tick; D terms assume exactly 0.1 s per loop | landVert.ks | Phase 4: `PIDLOOP` |
| Longitude degrees treated like latitude degrees for distance | landVert, land_noat_spot | Phase 4: `geoposition:distance` |
| `padFlat = false` never calls the function | land_noat_spot.ks | Phase 4 |
| Stages repeatedly once fuel is gone | landVert.ks | Phase 4: `auto_stage(minStage)` |

## Layout

```
boot/      streff_boot.ks - copies the mission to the ship and runs it
lib/       lib_util, lib_engine, lib_warp, lib_node, lib_orbit, lib_parts, lib_mission
steps/     launch, circularise, set_apsis, set_inclination, hohmann, capture,
           exec_node, warp, deploy, science, wait_for, chutes
missions/  one file per mission, setting MISSION (see _template.ks)
custom/    your own steps
archive/   the 2017 scripts, untouched, for reference
run.ks     start a mission by hand from the terminal
```

## Phases

1. **Tidy and structure** - done on branch `kos-1.5-refresh`.
2. **Libraries and simple components** - done and flown (Kerbin orbit, Mun
   transfer + capture + polar orbit, Kerbalism science):
   `exec_node` (was donode), `warp` (was warpTo), launch, circularise,
   hohmann, capture (was intercept), set_inclination, set_apsis, deploy,
   science, chutes, wait_for.
3. **Mission planner** - runner, boot file and resume-after-reboot done.
   Still to do: port the remaining missions (mun_return, munLand, minreturn,
   mun_graze, mingraze, minSurvey, kerbinSurvey); maybe an in-game GUI or a
   small web page to build profiles.
4. **Hard ones, together**
   - Airless landing - DONE, landed on the Mun (Dec 2026): `steps/land` + `lib/lib_land`
     replace land_noat, land_noat_spot, landVert and the six PID scripts.
     One vector controller (PIDLOOP on vertical speed, proportional on
     horizontal velocity towards the spot), deorbit timed over an optional
     target, flat-spot search in metres, optional CSV log to `0:/logs`.
     Test mission: `missions/mun_land`.
   - Take-off and return - DONE, flown Mun and back: `launch` now handles
     airless bodies (radar heights, terrain-safe pitch); `steps/return_home`
     replaces grazeHome/gohome (escape burn timed and tuned for a 30 km
     Kerbin periapsis, mid-course correction, warp to the atmosphere).
     Test mission: `missions/mun_land_return`.
   - Still to do: `go.ks` spaceplane; `grasshopper` hop tests.

6. **Rest of the Kerbin system** - written, awaiting test.
   - `match_plane` step (tilt + orientation, replaces set_inc_lan for
     transfers), built on `node_from_vector` (burn vectors to nodes without
     guessing kOS's axis handedness).
   - `hohmann` "freeReturn" option: free-return flybys (old graze missions).
   - `warp_dawn` step (replaces warpDawn): warp to sunrise, landed or in orbit.
   - Missions: `minmus_survey`, `minmus_land_return`, `mun_graze`,
     `minmus_graze`.

7. **Interplanetary** - first version written, awaiting test.
   - `lib_planet`: transfer windows from planet positions, ejection burn
     search round the parking orbit, closest-approach scoring (kOS predicts
     paths as if planned nodes are flown), patch-chain encounter checks.
   - Steps: `transfer_planet` (wait for window, eject, leave SOI),
     `course_correct` (early burn, and a final trim N days out); capture by
     engine burn with the existing `capture` step.
   - Mission: `duna_orbiter`. Next: Duna lander (atmospheric landing),
     Jool orbiter, aerocapture option, Duna relay ring.

5. **Comms relays** - DONE, Kerbin and Mun rings flown (Ariane carrier). One carrier drops 4 self-flying
   sats from a 3/4-period resonant orbit; each sat circularises and matches
   the ring period. Steps: `resonant_orbit`, `release`, `wait_separated`,
   `set_period`. Missions: `comsat_carrier_kerbin` + `comsat_kerbin`
   (1,000 km, Communotron 16 + DTS-M1 to the Mun), `comsat_carrier_mun` +
   `comsat_mun` (500 km equatorial, Communotron 16 + HG-5 to Kerbin).

## Testing loop

Nothing here has run in game yet. For each step: sandbox save, fixed test
craft, quicksave on the pad. Run with `runpath("0:/run", "<mission>").`,
then send back the terminal error text (file, line, message).

Test order: `launch` → `circularise` / `set_apsis` → `exec_node` with a
hand-made node → `kerbin_orbit` mission → `hohmann` + `capture` →
`mun_survey` mission → boot file + reboot mid-mission.

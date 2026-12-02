# kosScripts

kOS (Kerbal Space Program) scripts built around a mission planner: a mission
is a list of reusable steps plus your own custom ones.

Targets kOS 1.5.1 on KSP 1.12.4. See `PLAN.md` for the refresh plan and status.

## Installing

Copy (or symlink) this repo's folders into `Ships/Script/` in your KSP folder,
which kOS treats as the Archive volume `0:`.

## Flying a mission

**With the boot file:** in the VAB, set the kOS part's boot file to
`streff_boot.ks` and its name tag to the mission name (e.g. `kerbin_orbit`).
On the pad it compiles and copies everything to the ship, then flies the
mission. After a reboot it carries on from the step it was on.

**By hand:** in the terminal,

```
runpath("0:/run", "kerbin_orbit").      // run (resumes saved progress)
runpath("0:/run", "kerbin_orbit", 3).   // start at step 3
```

## Writing a mission

Copy `missions/_template.ks`. Each step is a lexicon:

```
global MISSION is list(
  lex("step", "launch", "alt", 80000),            // steps/launch.ks
  lex("step", "hohmann", "target", Mun),
  lex("step", "capture", "body", Mun, "pe", 30000),
  lex("step", "custom/plant_flag"),               // custom/plant_flag.ks
  lex("do", { parameter p. lights on. }, "label", "Lights on")
).
```

Every step file lists its options in the comment at the top. Custom steps
get the same lexicon as `p` and can use every library function.

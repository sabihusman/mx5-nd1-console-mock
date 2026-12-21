# MX-5 ND1 Console mock dashboard

Interactive UI mock of the satin aluminium console for a 2016 MX-5 ND1, with synthetic telemetry. It is not connected to a vehicle.

Live site: https://sabihusman.github.io/mx5-nd1-console-mock/

Current vs previous design: https://sabihusman.github.io/mx5-nd1-console-mock/compare.html

## Layout

- `dist/dashboard.html` is the editable dashboard. `dist/index.html` is the fixed 874 x 402 phone preview built from it.
- `dist/dashboard-rev33.html`, `dist/dashboard-rev32.html`, `dist/dashboard-rev31.html` and `dist/dashboard-rev30.html` are the previous accepted designs, frozen for reference. `dist/compare.html` flips between the current design and all four. See `docs/readable-revision-31.md` for what changed, including the revision 32 and 33 sections at its end.
- `assets/` holds the light theme, navigation icons and the car artwork that the build inlines.
- `tests/` holds the prototype regression tests. `docs/` and `screenshots/` hold the behavior specs and reference captures.
- `artifact/index.html` is the shell used by the claude.ai artifact copy.
- `ios/` is a demo iPhone app that shows the same dashboard. See `ios/README.md`.

## Working on it

```
python scripts/build-preview.py
node --test tests/*.test.cjs
node scripts/serve.cjs
```

Then open http://localhost:5173/. Pushing to `main` rebuilds, runs the tests and publishes `dist/` to GitHub Pages.

## Planning with BMAD

The [BMAD Method](https://docs.bmad-method.org/) (v7.2.0, core tools plus the method module) is installed for Claude Code. Its skills are in `.claude/skills/`, its config and helper scripts in `_bmad/`, and planning output will go to `_bmad-output/`. In Claude Code, type `/bmad` to ask what to do next.

`.python-version` pins the Python that `uv` uses for BMAD's helper scripts.

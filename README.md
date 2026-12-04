# MX-5 ND1 Console mock dashboard

Interactive UI mock of the satin aluminium console for a 2016 MX-5 ND1, with synthetic telemetry. It is not connected to a vehicle.

Live site: https://sabihusman.github.io/mx5-nd1-console-mock/

Current vs proposed variant: https://sabihusman.github.io/mx5-nd1-console-mock/compare.html

## Layout

- `dist/dashboard.html` is the editable dashboard. `dist/index.html` is the fixed 874 x 402 phone preview built from it.
- `dist/variant-readable.html` is a proposed "Readable" design variant, generated from the accepted dashboard by `scripts/build-variant.py`. `dist/compare.html` flips between the two. The accepted design is not modified.
- `assets/` holds the light theme, navigation icons and the car artwork that the build inlines.
- `tests/` holds the prototype regression tests. `docs/` and `screenshots/` hold the behavior specs and reference captures.
- `artifact/index.html` is the shell used by the claude.ai artifact copy.

## Working on it

```
python scripts/build-preview.py
python scripts/build-variant.py
node --test tests/*.test.cjs
node scripts/serve.cjs
```

Then open http://localhost:5173/. Pushing to `main` rebuilds, runs the tests and publishes `dist/` to GitHub Pages.

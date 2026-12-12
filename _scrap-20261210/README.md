# Scrap, 10 Dec 2026

- `nightly-integration.yml`: moved out of `.github/workflows/` when the overhaul branch became `main`. On `main` its daily schedule would start a GitHub Actions run every night. Pat's standing rule (29 Nov 2026): no GitHub Actions unless he asks for them directly. Move it back to `.github/workflows/` only on his word.
- `android-validation.yml` and `gauntlet-pr-checks.yml`: moved out of `.github/workflows/` on 11 Dec 2026, on Pat's "Yes to all" (9:12 PM ET) to the review's item that both still start GitHub Actions runs on pushes and pull requests. Same standing rule: no GitHub Actions unless he asks. Move them back only on his word.

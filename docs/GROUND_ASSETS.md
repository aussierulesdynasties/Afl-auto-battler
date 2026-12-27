# Ground models

The stadium models, seat files and baked textures in `assets/grounds/<slug>/` are not committed to
this repo. They live in the private repo `gabebartolo-spec/ard-asset-pipeline`, on the branch
`ground-assets`, at the same paths. Godot's `.import` file for each one stays here.

Why (director, 2026-11-26): every rebuild of a ground added another 20 to 60 MB to this repo's
history for good. `marvel.glb` alone had 24 versions. Old model versions were 1.3 GB of a 7 GB history,
and they grew by about 800 MB a week. Git LFS was ruled out because its free tier's 10 GB a month of
downloads would run out after a few CI checkouts.

## Working with them

- `tools/ground_assets.sh fetch` copies the pinned files into place. It takes seconds when nothing
  has changed, and skips files that are already right. `tools/run_tests.sh` and
  `tools/export_builds.sh` run it for you, and so does every CI job that uses the
  `.github/actions/epic-assets` action.
  They take 2.8 GB a worktree: for a local run of suites that load no ground, `SKIP_GROUNDS=1 tools/run_tests.sh ...`
  leaves them out (never in CI).
- `tools/ground_assets.sh strays`, and every fetch, warns about each file in a ground's folder that the pin does not name:
  the game draws every `seats_*.bin` there. It never deletes: publish what is yours, move out what is stale.
- **Changed a ground, or added a new one?** Build it into `assets/grounds/<slug>/` as before. Then run
  `tools/ground_assets.sh publish "why" [NEW PATH...]` and commit the `tools/ground_assets.lock` that
  it updates. You only need to name paths that are new: every path already pinned is re-published
  from your working copy. Also commit the new `.import` files. Never `git add -f` a model:
  `assets/grounds/.gitignore` ignores everything but `.import` files, and the CI lint job
  (`tools/check_epic_files.py`) fails if a model gets committed.
- **Pictures a model writes on import are ground files too.** A model whose `.import` says
  `gltf/embedded_image_handling=1` makes Godot's import write every picture inside it next to it, as
  `<model>_<picture>.<ext>` plus a `.import`. Publish those pictures with the model and commit their
  `.import` files: a checkout that loses one keeps its import cache, never writes it again, and the
  model fails to load (the MCG's seats and 46 backdrop models, 2026-12-03). CI's preflight job runs
  `tools/check_ground_pictures.py`, which fails naming any such picture that is not pinned, or whose
  pinned copy is not the one inside the model (a fresh import would write the model's copy over it).
- Two open PRs that both publish ground changes will conflict on the lock. Merge main in, run
  `tools/ground_assets.sh publish` again, and commit the new lock.
- Access works the same way as for the Epic files: your own GitHub sign-in, or `EPIC_ASSETS_TOKEN`.
  CI uses that same secret. A cloud Claude session attaches `gabebartolo-spec/ard-asset-pipeline`
  first.
- The lock pins one commit and a sha256 per file (`repo`, `branch`, `commit` lines, then
  `sha256  path`). `tools/ground_assets_diff.py BASE HEAD` lists the ground files whose pin changed,
  which is how ground-shots works out which grounds a PR touched. `tools/select_suites.py` runs the
  ground suites when the lock changes, and `tools/ground_packs/export.sh` names packs by the pinned
  hashes.

## History

The old model versions were removed from this repo's git history by the one-off rewrite of
2026-11-26, done together with the Epic purge (docs/EPIC_ASSETS.md, docs/HANDOFF_github_ci.md).

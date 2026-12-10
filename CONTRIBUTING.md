# Contributing to featuretale

Issues and pull requests are welcome. For anything larger than a fix, open an issue first so
we can agree on the approach. Read [ROADMAP.md](plugins/featuretale/ROADMAP.md) for what is
planned and what is deliberately left out.

## Repository layout

```
featuretale/
├── .claude-plugin/marketplace.json   # marketplace "featuretale", lists plugins/featuretale
├── plugins/
│   └── featuretale/
│       ├── .claude-plugin/plugin.json
│       ├── skills/                   # one folder per skill + _shared/ conventions
│       ├── agents/feature-reviewer.md
│       ├── scripts/                  # tracker, find-features, git-host, check-branch,
│       │                             # changed-coverage, ac-coverage, profile-check
│       ├── CHANGELOG.md
│       ├── ROADMAP.md
│       └── README.md
└── tests/
    ├── fixture-repo/                 # small sample app for end-to-end evaluation
    ├── run-tests.sh                  # script test suite
    └── README.md                     # end-to-end evaluation checklist
```

## Develop

```bash
claude --plugin-dir ./plugins/featuretale    # load your working copy for one session
claude plugin validate .                     # validate marketplace and plugin manifests
sh tests/run-tests.sh                        # script test suite
```

Guidelines:

- Scripts are POSIX sh + awk only, and must run on macOS, Linux and Git Bash on Windows.
  Add a test in `tests/run-tests.sh` for every script change.
- Keep each SKILL.md specific to its
  stage; rules shared by all stages belong in `skills/_shared/conventions.md`.
- A new gate must be mechanically checkable and report PASS, FAIL or NOT-EVALUATED.

## Releasing

1. Run `sh tests/run-tests.sh` and `claude plugin validate .`.
2. Run the end-to-end evaluation in [tests/README.md](tests/README.md) on the fixture repo.
3. Bump `version` in `plugins/featuretale/.claude-plugin/plugin.json` (semver, rules at the top
   of the CHANGELOG) and add a CHANGELOG entry.
4. Merge to `main` and tag `featuretale-v<version>`.

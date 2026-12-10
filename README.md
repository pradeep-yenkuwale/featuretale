# featuretale

Gated, test-first feature delivery for Claude Code. featuretale takes a feature from a rough
idea to a reviewed branch (idea → BRD → HLD → LLD → plan → build → review) and keeps each
feature's story in `architectures/<slug>/`: the docs, the decisions, and a tracker any
developer or agent can resume from.

| Plugin | Version | What it does |
| --- | --- | --- |
| [featuretale](plugins/featuretale/README.md) | 0.1.0 | Gated, test-first feature delivery: BRD → HLD → LLD → plan → build → review, plus small changes and bug fixes |

## Add the marketplace

```bash
claude plugin marketplace add pradeep-yenkuwale/featuretale
claude plugin install featuretale@featuretale --scope user
```

In a session: `/plugin marketplace add pradeep-yenkuwale/featuretale`, then `/plugin install featuretale@featuretale`,
then `/reload-plugins`. Project-scope setup for a team is in the
[featuretale README](plugins/featuretale/README.md#install).

## Repository layout

```
featuretale/
├── .claude-plugin/marketplace.json   # marketplace: name featuretale, lists plugins/featuretale
├── plugins/
│   └── featuretale/
│       ├── .claude-plugin/plugin.json
│       ├── skills/                   # one folder per skill + _shared/ conventions
│       ├── agents/feature-reviewer.md
│       ├── scripts/                  # tracker.sh, find-features.sh, git-host.sh, check-branch.sh
│       ├── CHANGELOG.md
│       └── README.md
└── tests/
    ├── fixture-repo/                 # small sample app used to test plugins end to end
    ├── run-tests.sh                  # script test suite
    └── README.md                     # how to run the end-to-end evaluation
```

## Releasing

1. Run `sh tests/run-tests.sh` and `claude plugin validate .`.
2. Run the end-to-end evaluation in [tests/README.md](tests/README.md) on the fixture repo.
3. Bump `version` in `plugins/<plugin>/.claude-plugin/plugin.json` (semver) and add a
   CHANGELOG entry.
4. Merge to `main` and tag `featuretale-v<version>`.

## License

[MIT](LICENSE). Maintained by [Pradeep Yenkuwale](https://github.com/pradeep-yenkuwale).
Issues and pull requests are welcome.

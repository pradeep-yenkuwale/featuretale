# featuretale fixture: calls

A deliberately tiny Node app (no dependencies, Node 20+) used to evaluate featuretale end to end.
It models one-to-one call sessions: `ringing → connected → ended`, plus `missed`,
`declined` and `failed`, and a registry that allows one active call per user.

```bash
npm test            # node --test test/
npm run lint        # flags console.log, debugger, TODO/FIXME in src/
npm run coverage    # node --test --experimental-test-coverage test/
```

The evaluation copies this folder to a scratch location, `git init`s it, and runs the featuretale
skills on a sample feature. See [../README.md](../README.md).

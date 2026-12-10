# /feature-continue question bank

Ask only what the repo can't answer, with suggested answers pre-filled from what you found.
★ = always asked when it applies.

## Which work

1. ★ **Which work do you want to continue?** Options: the current branch's work first, then
   other unfinished items, most recent first, each as `<slug> · <stage> <done>/<total> ·
   <last commit age>`, plus "something else".
2. **Switch branches?** (only when the work is on another branch) "You have uncommitted
   changes on `<current>`. Commit or stash them first, or stay here?"
3. **Pull first?** (only when behind upstream) "`<branch>` is <n> commits behind `origin`.
   Pull before continuing?" The user pulls; you don't.

## What happened since the last session

4. ★ **Is this where you stopped?** Show the summary; options: "yes", "no, I also did
   <...>" (free text), "show me the details".
5. **Several tasks in progress:** "T3 and T4 are both in progress. Which one do you want to
   resume?" (show the uncommitted files matched to each).
6. **Unrelated changes:** "These changes aren't part of <Tn>: <files>. Part of this task /
   leave them out / I'll handle them first?"
7. **Blocked task:** "<Tn> is blocked: <reason>. Has the decision been made? What is it?"
8. **Outside changes:** "Anything changed outside featuretale since then: commits by hand, a
   decision in a meeting, a changed requirement?"

## Next step

9. ★ **Continue with <next step>?** Options: the proposal (Recommended), a sensible
   alternative (another task, a status view), "stop here".

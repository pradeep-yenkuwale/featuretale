# LLD question bank

★ = required. Others may be answered "skip". Base every suggested answer on the code you
read: existing endpoint style, error format, schema conventions, test layout.

## Round 1: contracts and data

1. ★ **API contracts:** Which APIs are needed: REST, gRPC, GraphQL or WebSocket events?
   For each: request/response shapes and error codes. (Propose them, following the
   existing endpoints' style.)
2. ★ **Data model:** Which models and schema changes? Show the access patterns found (the
   main queries and writes with their frequency) and the index proposed for each; ask
   what's missing, the expected growth, and how long data is kept. Which migrations, are
   they reversible, and can old code keep running while they apply?
3. ★ **States:** Which states and transitions exist (e.g. call: ringing → connected →
   ended / missed / failed)? Who triggers each transition?
4. ★ **Test strategy:** Unit, integration and e2e scope, and the coverage target (default
   from `_project.md`)?

## Round 2: robustness

5. **Interfaces:** Show the proposed module interfaces and models (§2b). Does each sit in
   the right module, and do the dependencies point one way?

6. **Errors and retries:** How should we handle errors, retries, timeouts and idempotency
   (idempotency keys, at-least-once events)?
7. **Concurrency:** Any concurrency or race conditions to design for (e.g. both users
   calling each other at once, double submit, parallel workers)?
8. **Config and flags:** Which config values and feature flags, and their defaults per
   environment?

## Round 3 (only if needed)

- Confirm high-risk impact-map items and their characterisation tests.
- Confirm the Assumptions list.

# Diffloom

macOS menu bar app (Swift 6, SwiftUI, macOS 14+) that collects the changes made by
Claude Code and Codex sessions, groups related changes across sessions, and flags risk.
Read docs/SPEC.md before any work. Update docs/PROGRESS.md at the end of every task.

## Architecture rules
- All logic lives in Packages/DiffloomCore. The App target contains only SwiftUI views
  and thin glue. No business logic in views.
- Grouping, Risk, Sessions state machine and the event normalizer are PURE: data in,
  data out, no file access, no network, no Date() (pass the clock in).
- Run git by launching the git binary with Process. Never use a git library.
- Agent hooks must never block or fail an agent: the shim always exits 0 fast.
- Everything stays local. No network calls except 127.0.0.1 and the optional AI review.
- Never modify the user's repo or agent settings without a backup and a preview.

## Commands
- Test core:   cd Packages/DiffloomCore && swift test
- Gen project: xcodegen generate
- Build app:   xcodebuild -scheme Diffloom -destination 'platform=macOS' build
- Simulate:    tools/sim/run-scenario.sh coupon

## Code style
- Short, clear names. Structs and enums over classes. Value types in Core.
- Every public Core function has at least one unit test. Prefer table-driven tests.
- No force unwraps outside tests. Errors are typed enums.
- Keep files under about 300 lines.

## Working agreement
- Work in small steps. After each step run the tests and fix failures before continuing.
- Do not add dependencies other than GRDB without asking.
- Real hook payloads are the source of truth. Never invent payload fields. If unsure,
  look at Tests/DiffloomCoreTests/Fixtures.
- When something in SPEC.md is ambiguous, ask me instead of guessing.

## Phase workflow
The full plan, including each phase's prompt and "Done when" check, is in
docs/Diffloom-build-plan.pdf. Order: W, 0, 1, 2, 3, 4, 5, simulator, 6, 7, 8, 9, 10.
- One phase at a time. The phase's prompt in the PDF is the task definition, as amended
  by the "Amendments" section of docs/SPEC.md.
- Start each phase in plan mode: show the plan and wait for approval.
- When built, run every check that applies: swift test, xcodegen generate, xcodebuild
  build, and the phase's "Done when". Fix failures before reporting.
- Then STOP and report: (1) files built; (2) test pass and fail counts; (3) the "Done
  when" check with evidence; (4) known gaps; (5) exact commands to try it in two minutes.
- Update docs/PROGRESS.md and make one commit named "Phase N: <title>".
- End with "Phase N is complete and working. Continue to Phase N+1?" and wait for a yes.
- If a check still fails after three attempts, stop and explain. Never weaken a test,
  work around a failure or skip a "Done when" check.

## web/
The landing page in web/ is a separate Next.js project. The Swift rules above do not
apply to it. Commands: npm run lint, npm run typecheck, npm run build, npm test.
Do not deploy it; the owner deploys.

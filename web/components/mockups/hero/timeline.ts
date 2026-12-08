/**
 * The hero walkthrough as data. The demo moves through beats; each step in the control
 * bar covers a run of them. Everything on screen is derived from the current beat.
 */
export const beats = [
  { step: 0, ms: 1700 }, // 0: prompts are typed
  { step: 0, ms: 1300 }, // 1: agents edit
  { step: 1, ms: 1600 }, // 2: A finishes, its files travel
  { step: 1, ms: 2000 }, // 3: B finishes
  { step: 1, ms: 1700 }, // 4: C finishes
  { step: 2, ms: 2600 }, // 5: grouped
  { step: 3, ms: 3000 }, // 6: clash flagged
  { step: 4, ms: 1900 }, // 7: review window open
  { step: 4, ms: 1100 }, // 8: pointer reaches "Send back"
  { step: 4, ms: 2800 }, // 9: sent
] as const;

export const at = { edit: 1, grouped: 5, flagged: 6, review: 7, point: 8, sent: 9 } as const;

/** The beat in which each session finishes and hands its files over. */
export const doneAt = { A: 2, B: 3, C: 4 } as const;

/** Time a file takes to travel, and the gap between two files from one session. */
export const flight = { ms: 900, gap: 200 } as const;

export const steps = [
  { label: "Agents work", text: "Each agent works in its own terminal, on its own slice of the change." },
  { label: "Changes arrive", text: "As each one finishes, Diffloom picks up the files it touched." },
  { label: "Grouped", text: "Files that belong together become one review, with the reason written out." },
  { label: "Risk flagged", text: "Two sessions changed the same lines, so the group turns red." },
  { label: "You review", text: "Look once, then send the fix back to the agent that needs it." },
] as const;

/** Where a step starts when playing, and what to show when jumping to it while paused. */
export const stepStart = steps.map((_, step) => beats.findIndex((beat) => beat.step === step));
export const stepRest = [1, 4, 5, 6, 7] as const;

export const stepMs = (step: number) => beats.reduce((sum, beat) => sum + (beat.step === step ? beat.ms : 0), 0);

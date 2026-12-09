/* The rules Diffloom is specified to run: docs/SPEC.md, "Overlap detection" and "Risk rules". */
export const levels = [
  {
    name: "Critical",
    tone: "red",
    effect: "Turns the group red",
    rules: [
      { name: "Overlapping edits", look: "Two sessions on the same lines" },
      { name: "Sensitive files", look: ".env, *.pem, id_rsa, credentials" },
      { name: "Secrets added", look: "AKIA…, sk-…, BEGIN PRIVATE KEY" },
      { name: "Weakened tests", look: ".skip, xit, removed assertions" },
      { name: "Push and publish", look: "git push, npm publish, terraform apply" },
    ],
  },
  {
    name: "Warning",
    tone: "amber",
    effect: "Turns the group yellow",
    rules: [
      { name: "CI and infrastructure", look: ".github/workflows, Dockerfile, Terraform" },
      { name: "Dependencies", look: "package.json, requirements.txt, Package.swift" },
      { name: "Migrations", look: "Migration and schema files" },
      { name: "Destructive commands", look: "rm -rf, DROP TABLE, chmod 777" },
      { name: "Large deletions", look: "Over 200 lines or 40% of a file" },
    ],
  },
] as const;


// Порт скиллов Claude-версии (skills/) в канон goose (.agents/skills/): копирует тела
// и применяет $ARGUMENTS-замены — патч 5 из .agents/skills/DIVERGENCE.md.
// Применять после ре-инита spec-kit (патчи 1-4 уже должны быть на телах в skills/).
// Запуск из корня репо стандарта: node scripts/port-skills-to-goose.mjs
"use strict";
import fs from "node:fs";

const skills = [
  "speckit-constitution", "speckit-init-env", "speckit-specify", "speckit-clarify",
  "speckit-plan", "speckit-tasks", "speckit-checklist", "speckit-analyze",
  "speckit-implement", "speckit-git-initialize", "speckit-git-feature",
  "speckit-git-commit", "speckit-git-validate", "speckit-git-remote", "gitlab-issue",
];

const oldBlock = "## User Input\n\n```text\n$ARGUMENTS\n```\n\nYou **MUST** consider the user input before proceeding (if not empty).";
const newBlock = "## User Input\n\nThe user input is the request text that triggered this skill (goose loads the skill by name together with the request text; there is no `$ARGUMENTS` substitution). You **MUST** consider the user input before proceeding (if not empty).";

const rep = [
  [oldBlock, newBlock],
  ["## Context\n\n$ARGUMENTS", "## Context\n\nThe user request text (see User Input above)."],
  ["- Be skipped individually if already unambiguous in `$ARGUMENTS`", "- Be skipped individually if already unambiguous in the user's request"],
  ["**Understand user request**: Combine `$ARGUMENTS` + clarifying answers:", "**Understand user request**: Combine the user's request + clarifying answers:"],
  ["Context for prioritization: $ARGUMENTS", "Context for prioritization: the user's request (see User Input above)."],
  ["Context for task generation: $ARGUMENTS", "Context for task generation: the user's request (see User Input above)."],
  [
    "The text the user typed after `/speckit.specify` in the triggering message **is** the feature description. Assume you always have it available in this conversation even if `$ARGUMENTS` appears literally below. Do not ask the user to repeat it unless they provided an empty command.",
    "The text of the user's request that triggered this skill **is** the feature description. Assume you always have it available in this conversation. Do not ask the user to repeat it unless the request is empty.",
  ],
];

let total = 0;
const CR = "\r\n";
for (const s of skills) {
  let c = fs.readFileSync("skills/" + s + "/SKILL.md", "utf8");
  const before = c;
  let n = 0;
  for (const [a, b] of rep) {
    const aCR = a.split("\n").join(CR), bCR = b.split("\n").join(CR);
    while (c.includes(a)) { c = c.replace(a, b); n++; }
    while (c.includes(aCR)) { c = c.replace(aCR, bCR); n++; }
  }
  const fmEnd = c.indexOf("\n---", 4);
  const fm = c.slice(0, fmEnd);
  const hasName = /^name:/m.test(fm), hasDesc = /^description:/m.test(fm);
  fs.mkdirSync(".agents/skills/" + s, { recursive: true });
  fs.writeFileSync(".agents/skills/" + s + "/SKILL.md", c);
  if (c.includes("$ARGUMENTS")) console.log("!! LEFTOVER $ARGUMENTS: " + s);
  console.log(
    String(n).padStart(2) + " repl, fm " + (hasName ? "name" : "NO-NAME") + "/" + (hasDesc ? "desc" : "NO-DESC") +
    "  " + s + (before === c ? "  [NO CHANGES]" : "")
  );
  total += n;
}
console.log("total replacements:", total);

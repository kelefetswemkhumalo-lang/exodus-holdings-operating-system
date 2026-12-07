import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const html = readFileSync(new URL("../web/index.html", import.meta.url), "utf8");
const css = readFileSync(new URL("../web/ehos-design-system.css", import.meta.url), "utf8");

const requiredIds = [
  "authPanel", "accountPanel", "workspacePanel", "dash-overview",
  "dash-portfolio", "dash-workforce", "dash-governance", "dash-operations",
  "chiefOfStaffInbox", "cosCompany", "cosInstruction", "cosSubmit",
  "taskIntakeCard", "evidenceIntakeCard", "dashApprovals", "dashGates"
];

assert.equal((html.match(/<link rel="stylesheet" href="\/ehos-design-system\.css">/g) || []).length, 1,
  "Design stylesheet must be linked exactly once from the same origin.");

for (const id of requiredIds) {
  assert.ok(html.includes(`id="${id}"`), `Existing application element #${id} must remain present.`);
}

const requiredCss = [
  "--ehos-canvas:", "--ehos-surface:", "--ehos-ink:", "--ehos-muted:",
  "--ehos-navy:", "--ehos-gold:", "--ehos-green:", "--ehos-amber:",
  "--ehos-red:", "--ehos-focus:", "--ehos-space-4:", "--ehos-radius-lg:",
  ":focus-visible", "prefers-reduced-motion", "min-height: 44px",
  "@media (max-width: 760px)", "@media (max-width: 420px)",
  "@media (min-width: 900px)", "#workspacePanel", "#chiefOfStaffInbox"
];

for (const token of requiredCss) {
  assert.ok(css.includes(token), `Design stylesheet is missing required contract: ${token}`);
}

assert.ok(!/@import\s+/i.test(css), "External stylesheet imports are not allowed.");
assert.ok(!/url\(\s*['"]?https?:/i.test(css), "Remote assets are not allowed in the design stylesheet.");
assert.ok(!/https?:\/\//i.test(css), "Design stylesheet must not contain remote URLs.");

function assertBalancedCss(source) {
  let depth = 0;
  let quote = null;
  let comment = false;
  let escaped = false;

  for (let i = 0; i < source.length; i += 1) {
    const ch = source[i];
    const next = source[i + 1];

    if (comment) {
      if (ch === "*" && next === "/") {
        comment = false;
        i += 1;
      }
      continue;
    }

    if (quote) {
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch === "\\") {
        escaped = true;
        continue;
      }
      if (ch === quote) quote = null;
      continue;
    }

    if (ch === "/" && next === "*") {
      comment = true;
      i += 1;
    } else if (ch === "'" || ch === '"') {
      quote = ch;
    } else if (ch === "{") {
      depth += 1;
    } else if (ch === "}") {
      depth -= 1;
      assert.ok(depth >= 0, "CSS has an unmatched closing brace.");
    }
  }

  assert.equal(depth, 0, "CSS has unclosed rule blocks.");
  assert.equal(quote, null, "CSS has an unclosed string.");
  assert.equal(comment, false, "CSS has an unclosed comment.");
}

assertBalancedCss(css);

// Preserve the current application’s real workflow/authentication surface.
for (const contract of [
  "supabase.auth.getSession",
  "supabase.auth.getUser",
  "supabase.auth.mfa",
  "ehos_add_evidence",
  "ehos_add_task_dependency",
  "ehos_create_task",
  "ehos_founder_review_manual_result"
]) {
  assert.ok(html.includes(contract), `Existing application contract not found: ${contract}`);
}

console.log("PASS: design stylesheet is linked once and remains same-origin.");
console.log(`PASS: ${requiredIds.length} existing application elements remain present.`);
console.log(`PASS: ${requiredCss.length} design-system contracts are present.`);
console.log("PASS: CSS blocks, strings and comments are balanced.");
console.log("PASS: local-only asset policy is preserved.");
console.log("PASS: selected authentication and governed workflow contracts remain present.");
console.log("LIMITATION: static source verification only; no application, browser, authenticated workflow or WCAG conformance claim.");

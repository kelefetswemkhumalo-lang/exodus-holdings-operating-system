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

function attributeValue(tag, name) {
  const match = tag.match(new RegExp(`\\b${name}\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s>]+))`, "i"));
  return match?.[1] ?? match?.[2] ?? match?.[3] ?? "";
}

const staticMarkup = html.slice(0, html.indexOf("<script") === -1 ? html.length : html.indexOf("<script"));
const labelMatches = [...staticMarkup.matchAll(/<label\\b([^>]*)>([\\s\\S]*?)<\\/label>/gi)];
const fieldTags = [...staticMarkup.matchAll(/<(input|select|textarea)\\b[^>]*>/gi)].map((match) => match[0]);
const explicitLabelIds = new Set(labelMatches
  .map((match) => attributeValue(match[0], "for"))
  .filter(Boolean));
const wrappedControlIds = new Set();
for (const match of labelMatches) {
  for (const field of match[2].matchAll(/<(?:input|select|textarea)\\b[^>]*\\bid=["']([^"']+)["'][^>]*>/gi)) {
    wrappedControlIds.add(field[1]);
  }
}
const unlabelledControls = fieldTags.filter((tag) => {
  const type = attributeValue(tag, "type").toLowerCase();
  if (["hidden", "submit", "button", "reset", "image"].includes(type)) return false;
  const id = attributeValue(tag, "id");
  return !(id && (explicitLabelIds.has(id) || wrappedControlIds.has(id)))
    && !attributeValue(tag, "aria-label")
    && !attributeValue(tag, "aria-labelledby");
});
assert.deepEqual(unlabelledControls, [],
  "Every statically rendered input, select and textarea must have an explicit or wrapping label, or an ARIA name.");
const orphanLabelTargets = [...explicitLabelIds].filter((id) =>
  !fieldTags.some((tag) => attributeValue(tag, "id") === id)
);
assert.deepEqual(orphanLabelTargets, [], "Every explicit label-for target must identify an existing form control.");

const staticIds = [...staticMarkup.matchAll(/<[a-z][^>]*\\bid=["']([^"']+)["'][^>]*>/gi)].map((match) => match[1]);
assert.equal(new Set(staticIds).size, staticIds.length, "Static application markup must not contain duplicate element IDs.");

const expectedViews = [
  "dash-overview", "dash-portfolio", "dash-workforce", "dash-governance", "dash-operations"
];
const dashboardViews = [...html.matchAll(
  /<div id="(dash-(?:overview|portfolio|workforce|governance|operations))" class="dash-view( hidden)?">/g
)];
assert.deepEqual(
  dashboardViews.map((match) => match[1]),
  expectedViews,
  "All five existing dashboard views must remain present and ordered."
);
dashboardViews.forEach((match, index) => {
  assert.equal(Boolean(match[2]), index !== 0,
    "Only Overview should be visible by default; the other four views must start hidden.");
});
for (const view of ["overview", "portfolio", "workforce", "governance", "operations"]) {
  assert.ok(html.includes(`data-dash-view="${view}"`), `Navigation entry for ${view} must remain present.`);
}
assert.ok(
  html.includes('document.querySelectorAll(".dash-view").forEach(view=>view.classList.toggle("hidden",view.id!=="dash-"+name))'),
  "Existing view navigation must continue to toggle the hidden state on the selected view."
);
assert.ok(
  html.includes(".dash-view.hidden{display:none!important}"),
  "Dashboard hidden-state CSS must outrank the design shell's default display rule."
);
assert.ok(
  css.includes("#workspacePanel > .dash-view {\n  display: block;"),
  "Design shell's dashboard view layout rule must remain explicit and covered by the hidden-state guard."
);

const requiredCss = [
  "--ehos-canvas:", "--ehos-surface:", "--ehos-ink:", "--ehos-muted:",
  "--ehos-navy:", "--ehos-gold:", "--ehos-green:", "--ehos-amber:",
  "--ehos-red:", "--ehos-blue:", "--ehos-focus:", "--ehos-muted-soft:",
  "--ehos-surface-soft:", "--ehos-control-border:", "--ehos-space-4:", "--ehos-radius-lg:",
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

const overviewAreas = ["metrics", "signals", "posture", "entities", "audit", "command"];
for (const area of overviewAreas) {
  assert.ok(
    new RegExp("grid-area:\\s*" + area + ";").test(css),
    "Executive overview ordering is missing the " + area + " region."
  );
}
assert.ok(css.includes("#dash-overview > .dash-grid:nth-child(2)"), "Primary metric summary must precede workflow actions.");
assert.ok(css.includes("@media (max-width: 760px)"), "Compact overview layout must be defined.");

function cssColour(value) {
  if (!value.startsWith("--")) return value.toLowerCase();
  const match = css.match(new RegExp(value + ":\\s*(#[0-9a-fA-F]{6})"));
  assert.ok(match, "Missing six-digit colour token " + value + ".");
  return match[1].toLowerCase();
}

function relativeLuminance(hex) {
  const channels = [1, 3, 5].map((offset) => {
    const channel = Number.parseInt(hex.slice(offset, offset + 2), 16) / 255;
    return channel <= 0.04045
      ? channel / 12.92
      : ((channel + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2];
}

function contrastRatio(foreground, background) {
  const fg = relativeLuminance(cssColour(foreground));
  const bg = relativeLuminance(cssColour(background));
  const lighter = Math.max(fg, bg);
  const darker = Math.min(fg, bg);
  return (lighter + 0.05) / (darker + 0.05);
}

const contrastPairs = [
  ["--ehos-ink", "--ehos-canvas"],
  ["--ehos-ink-strong", "--ehos-surface"],
  ["--ehos-muted", "--ehos-surface"],
  ["--ehos-muted-soft", "--ehos-surface-soft"],
  ["--ehos-gold", "--ehos-surface"],
  ["--ehos-green", "--ehos-green-soft"],
  ["--ehos-amber", "--ehos-amber-soft"],
  ["--ehos-red", "--ehos-red-soft"],
  ["--ehos-blue", "--ehos-blue-soft"],
  ["--ehos-focus", "--ehos-surface"],
  ["#ffffff", "--ehos-gold"],
  ["#c8d3e1", "--ehos-navy"],
  ["#dce6f1", "#203651"],
  ["#e0c38d", "--ehos-navy"],
  ["#657285", "--ehos-surface"],
  ["#5f697a", "#f0f2f4"],
  ["#515c6b", "#e8ebef"],
  ["#4f4b42", "#fbf8f1"],
  ["#26384f", "#eef1f4"]
];

for (const [foreground, background] of contrastPairs) {
  const ratio = contrastRatio(foreground, background);
  assert.ok(
    ratio >= 4.5,
    "WCAG AA normal-text contrast failed: " + foreground + " on " + background + " = " + ratio.toFixed(2) + ":1"
  );
}

const controlBorderRatio = contrastRatio("--ehos-control-border", "#ffffff");
assert.ok(
  controlBorderRatio >= 3,
  "Interactive control boundary contrast must be at least 3:1; got " + controlBorderRatio.toFixed(2) + ":1"
);

// Preserve the current application’s real workflow/authentication surface.
for (const contract of [
  "supabase.auth.getSession",
  "supabase.auth.getUser",
  "supabase.auth.mfa",
  "ehos_add_evidence",
  "ehos_create_task",
  "ehos_founder_review_manual_result"
]) {
  assert.ok(html.includes(contract), `Existing application contract not found: ${contract}`);
}

console.log("PASS: design stylesheet is linked once and remains same-origin.");
console.log(`PASS: ${requiredIds.length} existing application elements remain present.`);
console.log(`PASS: ${requiredCss.length} design-system contracts are present.`);
console.log("PASS: CSS blocks, strings and comments are balanced.");
console.log("PASS: executive overview orders metrics, workflow signals, posture, entity visibility, audit and command entry.");
console.log("PASS: local-only asset policy is preserved.");
console.log("PASS: selected authentication and governed workflow contracts remain present.");
console.log(`PASS: ${contrastPairs.length} text/background pairs meet the 4.5:1 WCAG AA contrast threshold.`);
console.log(`PASS: default interactive control boundary contrast is ${controlBorderRatio.toFixed(2)}:1 (minimum 3:1).`);
console.log("LIMITATION: static source verification only; no application, browser, authenticated workflow or WCAG conformance claim.");

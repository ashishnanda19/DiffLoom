/**
 * Demo data for every product mockup. It is invented, and it follows the app's own rules:
 * three sessions, seven files, one real line overlap (cart.js), one dependency change and
 * two money-sensitive files. "Docs cleanup" is already reviewed, so one group is ready.
 */
export type Tone = "red" | "amber" | "green" | "accent" | "grey";
export type AgentId = "A" | "B" | "C" | "D";

export const coupon = {
  name: "Coupon feature",
  sessions: ["A", "B", "C"] as AgentId[],
  files: [
    { path: "coupon.js", by: ["A"], add: 38, del: 0 },
    { path: "cart.js", by: ["A", "B"], add: 21, del: 6 },
    { path: "checkout.js", by: ["B"], add: 34, del: 5 },
    { path: "CouponBox.js", by: ["B"], add: 46, del: 0 },
    { path: "package.json", by: ["B"], add: 1, del: 0 },
    { path: "coupon.test.js", by: ["C"], add: 29, del: 0 },
    { path: "checkout.test.js", by: ["C"], add: 17, del: 2 },
  ],
  reasons: [
    "checkout.js references applyCoupon from coupon.js",
    "coupon.test.js is the test for coupon.js",
    "One prompt in session B changed checkout.js and CouponBox.js",
  ],
};

export const docsGroup = { name: "Docs cleanup", sessions: 1, files: 2 };

export const flags = [
  { tone: "red", level: "Critical", title: "Two sessions changed the same lines", where: "cart.js, lines 18 to 22, A and B" },
  { tone: "amber", level: "Warning", title: "A dependency was added", where: "package.json, B" },
  { tone: "amber", level: "Review carefully", title: "Money-sensitive code changed", where: "checkout.js, B" },
  { tone: "amber", level: "Review carefully", title: "Money-sensitive code changed", where: "coupon.js, A" },
] as const;

export const aiFindings = [
  { file: "coupon.js", title: "applyCoupon can return a negative total" },
  { file: "coupon.test.js", title: "No test covers an expired code" },
] as const;

export type DiffLine = { kind: "ctx" | "add" | "del"; old?: number; new?: number; text: string };

export const checkoutDiff: DiffLine[] = [
  { kind: "ctx", old: 12, new: 12, text: "export function checkout(cart, code) {" },
  { kind: "ctx", old: 13, new: 13, text: "  const subtotal = sum(cart.items);" },
  { kind: "del", old: 14, text: "  const total = subtotal + cart.shipping;" },
  { kind: "add", new: 14, text: "  const discount = applyCoupon(cart, code);" },
  { kind: "add", new: 15, text: "  const total = subtotal - discount + cart.shipping;" },
  { kind: "ctx", old: 15, new: 16, text: "  return { subtotal, total };" },
  { kind: "ctx", old: 16, new: 17, text: "}" },
];
/** Index in checkoutDiff of the line the margin note points at. */
export const flaggedLine = 4;

export const sessionList: { name: string; task: string; state: "Working" | "Needs you" | "Done" | "Stale"; when: string }[] = [
  { name: "Search filters", task: "shop-search", state: "Working", when: "now" },
  { name: "Order emails", task: "shop-mail", state: "Needs you", when: "1 min ago" },
  { name: "Agent A: applyCoupon", task: "shop", state: "Done", when: "4 min ago" },
  { name: "Agent B: coupon box", task: "shop", state: "Done", when: "3 min ago" },
  { name: "Agent C: coupon tests", task: "shop", state: "Done", when: "2 min ago" },
  { name: "Image upload spike", task: "shop-media", state: "Stale", when: "41 min ago" },
];

/** What each session types, edits and hands over, in the order the hero demo plays it. */
export const sessions = [
  {
    id: "A",
    agent: "Claude Code",
    soon: false,
    prompt: "add applyCoupon to the cart",
    edit: "Edit coupon.js",
    lines: "+38",
    done: "Added applyCoupon() in coupon.js",
    files: ["coupon.js", "cart.js"],
  },
  {
    id: "B",
    agent: "Codex",
    soon: true,
    prompt: "add a coupon box at checkout",
    edit: "Edit checkout.js",
    lines: "+34",
    done: "checkout.js now calls applyCoupon()",
    files: ["cart.js", "checkout.js", "CouponBox.js", "package.json"],
  },
  {
    id: "C",
    agent: "Claude Code",
    soon: false,
    prompt: "write tests for coupons",
    edit: "Write coupon.test.js",
    lines: "+29",
    done: "Wrote coupon.test.js, 6 passing",
    files: ["coupon.test.js", "checkout.test.js"],
  },
] as const;

/** The clash in cart.js: session B replaced the line session A wrote. */
export const cartClash = [
  { kind: "ctx", line: 18, by: "", text: "export function total(cart) {" },
  { kind: "del", line: 19, by: "A", text: "  return sum - cart.discount;" },
  { kind: "add", line: 19, by: "B", text: "  return sum + cart.shipping;" },
  { kind: "ctx", line: 20, by: "", text: "}" },
] as const;

export const sendBackPrompt =
  "In cart.js, sessions A and B both changed lines 18 to 22. Keep one total calculation and add a test for it.";

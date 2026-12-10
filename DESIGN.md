---
name: Diffloom
description: Several agent threads become one review.
colors:
  bg: "#f6f7f9"
  surface: "#ffffff"
  ink: "#0e1220"
  muted: "#5b6173"
  line: "#e4e7ef"
  accent: "#4f46e5"
  tint: "#eef0ff"
  dark: "#0b0e17"
  red: "#e5484d"
  amber: "#f5a524"
  green: "#30a46c"
  red-ink: "#a91e25"
  amber-ink: "#805000"
  green-ink: "#176540"
  red-soft: "#fdebec"
  amber-soft: "#fef2dc"
  green-soft: "#e4f4ec"
typography:
  display:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(48px, 8vw, 96px)"
    fontWeight: 700
    lineHeight: 1.02
    letterSpacing: "-0.03em"
  headline:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(34px, 5vw, 56px)"
    fontWeight: 700
    lineHeight: 1.02
    letterSpacing: "-0.03em"
  serif-line:
    fontFamily: "Instrument Serif, ui-serif, Georgia, serif"
    fontSize: "1.08em"
    fontWeight: 400
    lineHeight: 1.02
    letterSpacing: "-0.012em"
  title:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 600
    letterSpacing: "-0.01em"
  body:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "17px"
    lineHeight: "28px"
  body-small:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "14.5px"
    lineHeight: "24px"
  label:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 600
    letterSpacing: "0.12em"
  code:
    fontFamily: "JetBrains Mono, ui-monospace, Menlo, monospace"
    fontSize: "11.5px"
    lineHeight: 1.75
rounded:
  panel: "16px"
  card: "24px"
  pill: "999px"
spacing:
  grid-gap: "12px"
  gutter-small: "16px"
  gutter: "24px"
  section-small: "72px"
  section: "120px"
components:
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.surface}"
    rounded: "{rounded.pill}"
    padding: "0 24px"
    height: "48px"
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    padding: "0 24px"
    height: "48px"
  card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.card}"
  inner-panel:
    backgroundColor: "{colors.bg}"
    rounded: "{rounded.panel}"
  tag-accent:
    backgroundColor: "{colors.tint}"
    textColor: "{colors.accent}"
    rounded: "{rounded.pill}"
    padding: "2px 8px"
  tag-risk:
    backgroundColor: "{colors.red-soft}"
    textColor: "{colors.red-ink}"
    rounded: "{rounded.pill}"
    padding: "2px 8px"
---

# Design System: Diffloom

## Overview

**Creative North Star: "Many threads, one cloth"**

Separate agent sessions are threads; one review is what they are woven into. The surface
is calm and cool so that the few coloured signals mean something. Product views are drawn
in HTML with demo data, large and legible, and sit inside white cards with plenty of air
around them.

**Key Characteristics:**
- Cool off-white ground, deep ink, one indigo accent.
- Two-voice headings: heavy Inter, then an italic serif line.
- Soft, deep shadows and generous corners. Dark is for terminals and the announcement
  strip; the page ends as light as it starts.
- Pictures move to explain what happens, and one switch stops them all.

## Colors

A cool neutral field with a single accent and a separate set of status hues.

### Primary
- **Indigo thread** (`accent`): links, focus rings, check marks, threads, the logo, and the
  bright end of the primary button gradient. `tint` is its soft fill.

### Neutral
- **White**: the page ground is plain white (owner's choice, 2026-12-11).
- **Mist** (`bg`, #f6f7f9): the inner panels of cards, so they read as inset on white.
- **White** (`surface`): cards and popovers.
- **Ink** (`ink`), **Slate** (`muted`), **Hairline** (`line`): text, secondary text, borders.
- **Night** (`dark`): terminals.

### Status
- **Red, amber, green**: dots and fills for risk and session state. Their `-ink` shades
  are for text on the matching `-soft` fill, so small labels pass AA contrast.

### Named Rules
**The Status-Only Rule.** Red, amber and green appear only where they report risk or
session state. Window buttons stay grey.

## Typography

**Display and body:** Inter. **Second voice:** Instrument Serif italic. **Code:** JetBrains Mono.

### Hierarchy
- **Display**: the hero headline only.
- **Headline**: section headings, each followed by its serif line.
- **Title**: card and plan names.
- **Body / body-small**: prose, capped near 36 to 44rem; `text-wrap: pretty`.
- **Label**: the uppercase eyebrow, in a plain white pill (no dot), above a section heading.
- **Code**: terminals, file names and diffs.

### Named Rules
**The Two-Voice Rule.** The serif italic is the second line of a heading. It is never used
for body text, buttons or labels.

## Layout

One centred column, 1168px including gutters (16px on phones, 24px from 640px). Sections
are 72px apart in padding on phones and 120px from 768px. Section headings are centred.
Features use a 12-column bento from 1024px (8+4, 4+4+4, 4+8), two columns from 768px,
one on phones, with 12px gaps. Thread lines around the hero popover appear from 1200px;
below that the terminals stack under the popover. Below 1024px the nav links move behind
a menu button beside Download. No page scrolls sideways at 375px.

## Elevation & Depth

Hybrid: tonal layering (paper, white, paper again inside a card) plus soft shadows.

### Shadow Vocabulary
- **Soft** (`0 24px 60px rgba(14,18,32,0.08)`): resting cards.
- **Float** (`0 32px 70px rgba(14,18,32,0.28)`): terminals and the popover.
- **Chip** (`0 6px 16px rgba(14,18,32,0.08)`): selected tab, secondary button hover.
- **Glow** (`0 10px 26px rgba(79,70,229,0.34)`): the primary button, with a white inset top edge.

## Shapes

Cards are 24px, inner panels 16px, and every button, tag, chip and tab is a full pill.
The nav is a pill that floats 12px below the top edge. Borders are 1px hairlines.

## Components

### Buttons
Flat pills. Primary is solid `accent` with white text; it darkens and lifts 1px on hover.
Secondary is white with a
hairline. The main action always reads "Download", with the Apple logo: 48px high, 40px in
the navigation (no icon below 360px), 52px in the closing section.

### Logo
The owner's mark and lettering: two slanted bars and a D in deep blue fading to black, beside
"Diffloom" (`components/ui/Logo.tsx`, `logoPaths.ts`; files in `web/public/brand/`). The
lockup goes in the navigation, footer and sharing image; the mark alone in small product
views; on a white tile as the app icon; in one colour in the menu bar. The lettering is part of the logo, not a font: never
retype it.

### Cards
White, hairline border, soft shadow, 8px padding around an inner paper panel that holds
the product view. Feature cards lift 4px on hover.

### Tags and dots
11px semibold pills on soft fills; 8px dots for state.

### Tabs
A pill track with a white selected pill. Arrow, Home and End keys move. Panels share one
grid cell and cross-fade in 300ms, so the height never jumps. While on screen they turn
every 5s, with a line filling the selected tab, until the visitor focuses or clicks one.

### Inputs
Pill, 48px high, grey border that turns red when invalid, with the message underneath.

### Navigation
A floating glass pill: logo, 14px slate links of one short phrase at most (the review
window is "Review"), Download. On scroll it narrows from 1120px to
900px and its shadow deepens. A tint highlight slides to the hovered or current section, a
2px line shows reading progress, and the logo turns on hover. The phone menu drops under
the bar, closes on Escape, and holds the pause control below 640px.

### Product windows
Dark terminals with grey window buttons and the agent's own mark; a white popover with
session chips above the review group, which states why it was grouped. Product text is
always sharp: no blur filters and no faded windows.

### Agent marks
Claude and Codex marks are used as their owners ship them, always beside the written name.
The footer carries no trademark note, at the owner's request. Sources: `web/public/logos/README.md`.

### Hero walkthrough
The one authored motion on the page, in five steps: agents work, changes arrive, files
group, the clash is flagged, the fix is sent back. Prompts type, file chips travel the
threads, and rows land as they arrive. It has Pause, five step buttons with progress, and
a caption. It waits while off screen. With reduced motion it rests on the flagged review
and does not start by itself.

### Risk rules panel
One white card in two columns, Critical and Warning, each headed by its tag and what it does
to a group; hairline rows with the rule's name and, in mono, what it looks for; a footnote
for the review-carefully rule. Still, apart from the usual reveal and a row tint on hover.
Wording follows `docs/SPEC.md`.

### Closing section and footer
The footer ends with "Made with ♥ by Ashish": a gradient pink heart that double-beats and lets
three little hearts float up (web/components/site/MadeWith.tsx, web/app/heart.css).
Both sit on the page's own background, with one hairline between them. The closing section:
the mark, bobbing gently, the two-voice heading, one sentence, the Download button at 52px
and the requirement line. The footer: brand with profile icons, three link columns (two per
row on phones), a hairline, the build line and tagline, then the name in very large
Instrument Serif italic in a pale `#e8eaf3`, cut off by the bottom of the page.

### Motion
Motion explains: files gather into a group, a flag appears, a revert leaves a backup, one
diff leaves only when AI review is switched on. Around that, quieter movement: section
reveals, backdrop light, drawn underlines, rotating borders.

- **Resting is finished.** An element's un-animated style is the completed picture, so
  pausing, reduced motion and no script all show something whole. Add motion as keyframes
  from a starting state, never by hiding the resting state.
- **Only on screen.** `<Motion>` pauses everything inside it while out of view.
- **Startup polish (web/app/polish.css).** Hero parts arrive once in order (`.hero-in`); a drawn
  thread with an end node (`<Connector />`) joins each pair of sections (none runs into the closing
  logo); the risk panel gets a slow scan line; How it works fills its nodes in order; the privacy
  wire touches both cards; the closing section runs light along threads into the mark. The primary
  button glints every few seconds.
- **Interaction layer (web/app/interact.css, `ScrollFx`).** Cards carry no light inside them;
  on hover `.spot` lifts with a section-coloured border and shadow; the
  pricing card leans towards the pointer (`data-tilt`); the hero walkthrough, review window and
  privacy diagram rise and flatten as they scroll in (`data-scrub`); background light moves at its
  own pace (`data-parallax`); headline words rise from masks; a soft light trails the pointer
  across the hero. Existing animations were enriched, not added to: reveals clear a soft blur,
  feature mocks swell on hover and keep moving between beats (bobbing chips, beating dots, sheen on
  bars, glowing session card, waving flags), risk rows and privacy lines arrive one by one, review
  panels slide as they trade places. All of it is driven by data attributes, with finished fallbacks.
- **One switch.** "Pause animations" (bottom right; in the menu on phones) stops every
  animation. The nav progress line stays, since the visitor's own scroll drives it.
- **Reduced motion** removes every animation and the switch.
- **Section dissolve (web/app/bands.css, `ScrollFx`).** Each `[data-seam]` block arrives
  blurred and faint and sharpens over about two-thirds of a screen of scrolling.
- **Plain white page (web/app/bands.css, web/app/embed.css).** Every section sits on white: no
  washes, drifting glows, auroras or film grain. Section labels and their live dots use the one
  indigo accent (`--pop`). Cards are solid white with a hairline grey rim and a soft neutral
  shadow; the review window frame is light grey (#eef0f4); inner panels use `bg`. The hero keeps
  only the thin indigo threads (no dot grid). Buttons wobble like jelly on hover; labels pop in.
- **Bit, the pixel critter (web/components/mascot/BitBot.tsx, BitGuide.tsx, web/app/mascot.css).**
  Small and quiet (58px docked, 44px on phones), with a deep indigo palette, a soft ground shadow
  and no coloured glow; motion is slow (5px bob, 2° sway). Glass speech bubble beside its head.
  An original character: a rounded violet block (32 by 27 art pixels) with an ink outline, an
  antenna whose bulb glows in the section's `--pop`, shiny eyes, blush, a cat mouth, stubby arms
  and two chunky feet. One Bit for the whole site: it starts beside the hero headline on wide
  screens (`[data-bit-home]`) and flies in an arc to the bottom-left corner as you scroll; on phones
  it starts in the corner. It says one true line per section. Idle: bobs, sways, blinks twice,
  antenna wiggles, feet step, eyes follow the pointer (wander on touch). Hover: ^ ^ eyes, smile,
  blush, waving arm, hearts. Tap: coin flip and confetti. Decorative, `aria-hidden`.
- CSS and IntersectionObserver only; no animation library.

## Mac app main window

The app's main window (`App/Main/`) follows the same calm rules, with a native feel modeled on
hearagent.app's dashboard. Tokens live in `App/Main/Theme.swift`.

- **Frame.** A grey canvas holds a 236pt sidebar and a rounded sheet (radius 18, hairline rim,
  soft shadow) inset 10pt from the window edge. The title bar is hidden; traffic lights sit on
  the canvas.
- **Sidebar.** "Diffloom." wordmark (the full stop in the accent), a Search field showing ⌘K,
  pages under small spaced-capital headings (Review, Rules, Workspace). The selected row is a
  white pill whose icon sits in a filled accent square. A card at the bottom says whether
  Diffloom is listening and which agents are connected.
- **Pages.** A 30pt bold title with a one-line grey subtitle, then white cards (radius 16) and
  spaced-capital section labels. Buttons are capsules: filled accent for the main action, white
  with a hairline for the rest. Key hints are small grey chips ("⇧⌘↩ Approve group").
- **Sessions board.** Three tinted lanes with a coloured dot and a monospaced capital title;
  white session cards with the agent mark, the first prompt, state, age, folder and files.
- **Themes.** Classic (near-black accent, neutral greys) and Indigo (#4F46E5 light, #8B85FF dark,
  cool greys). Both have a light and a dark side; the app opens light, and Settings offers Dark
  and Match system. Risk and session colours never change with the theme.

## Do's and Don'ts

### Do:
- **Do** show the product with legible HTML views and demo data.
- **Do** say what is not yet built ("In development", "First build coming soon"). Codex
  carries no label of its own, at the owner's request.
- **Do** keep a visible focus ring on every control.

### Don't:
- **Don't** add a second accent or use status colours as decoration.
- **Don't** add testimonials, user counts or company logos that do not exist.
- **Don't** copy text, icons, artwork or code from reference sites.
- **Don't** write a fixed number of agents into headlines; people run one or many.

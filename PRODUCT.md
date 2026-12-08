# Product

<!-- impeccable:product-schema 1 -->

All facts below are taken from docs/Diffloom-build-plan.pdf (written by the owner), not
from a separate interview.

## Platform

web

(This record covers the landing page in web/. The product itself is a macOS app.)

## Stack

Next.js (App Router), TypeScript, Tailwind CSS. Fonts through next/font. Deploy target:
Vercel. No UI kit.

## Users

Developers who run Claude Code and Codex sessions, often several at once, and must review
what those agents changed. It must also be useful with a single agent.

## Product Purpose

A macOS menu bar app that gathers what coding agents changed, groups related changes into
one review, and flags risky or conflicting ones. Success: the developer reviews one group
in one window instead of one terminal per agent.

## Positioning

It looks across sessions: which changes belong together, which overlap, which carry risk.
Local-only, cross-tool, light.

## Capabilities and Constraints

In development; no build can be downloaded yet. Codex support is "Soon". AI review is
optional, off by default, and sends one group's diff through the user's own Claude Code
login. No cloud, accounts or telemetry. macOS 14 or later.

Undecided: public contact email, paid pricing, domain.

## Brand Commitments

Name: Diffloom. Owner: Ashish Kumar Nanda. Colours, type, radii and copy are fixed in the
Phase W prompt of the build plan.

## Evidence on Hand

No users, testimonials, press, benchmarks or screenshots of a real app. None may be
invented. Product mockups use demo data and are drawn in HTML and CSS.

## Product Principles

- Claim only what is true; mark what is not built.
- Show why: every grouping and flag states its reason.
- Local first.
- Never destroy work without a backup.

## Accessibility & Inclusion

AA contrast or better, keyboard operable, visible focus, reduced motion respected.

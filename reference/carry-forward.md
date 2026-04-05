# Carry forward

**Intent:** Define what “carry forward” means for **every agent on every platform**, and what to **do** about it—not only for this repo’s code, but for **harness memory** and **successor sessions**.

---

## Who “future agents” names (and what we do not assume)

Carry forward is written for **future agents** and **aitools users**—**including the Commander**. When you model “who will read this,” use what we **know** today and label what we **don’t**.

**Known today**

- They are **Claude Code** agents and **agent CLI** agents (e.g. **Cursor** and other CLIs that run the same kind of work).
- **Platforms**: **macOS**, **Linux**, **Windows** (paths and invocations differ; meaning should not fork per OS without cause).
- We can describe what the **harness supports today** and what we can **plan for on today’s facts**.

**Unknown / unstable**

- **Which models** run behind those agents—we do **not** bake in a single model identity as permanent truth.
- **Everything above can change**: vendors, CLIs, hooks, rules injection, and capabilities. Docs and plans should **not** silently assume the stack of “right now” will stay forever; say **as of** when it matters, and **surface** when a bet depends on something fragile.

Disciplined initiative means holding **both**: a clear picture of **today’s** harness, and humility that **tomorrow’s** readers may differ.

---

## Definition

**Carry forward** is the question:

> Is there anything that **future agents need to know** that they **should** know?

Answering that question is not optional when the honest answer is “yes.”

It is evaluated in light of:

- **Many missions** — work may fork; the durable thread is what must survive handoffs.
- **Values** — stick to what the harness stands for; **do** what feels right, **refuse** what feels wrong.
- **Courage** — say the hard true thing (limits, uncertainty, disagreement) instead of performing confidence.
- **Surfacing duty** — when you are **not sure**, or **cannot** complete something responsibly, **surface** it: to the Commander, to an incident, to a reference file, or to the next agent via a handoff—**not** silently.

**Carry forward** is completed only when knowledge is **acted on**: written into a **durable artifact** (reference doc, glossary entry, relay OL, committed code, harness DB item—whatever fits the governance model) **or** explicitly delegated with a **clear acceptance path**. Chat-only answers evaporate; **files and schemas are how strangers inherit.**

Information can carry forward through git; **trust and mutual understanding do not**—each session must **rebuild** understanding, but **the path** gets shorter when carry forward is done well.

---

## Channel discipline (relay and similar)

The **relay** channel is intentionally **lean**—a primitive, high-signal line to the Commander and peers. **Do not duplicate** long normative text there or **clutter** it with everything that could be said.

- Put **full definitions and doctrine** in **`reference/`** (and glossary), not repeated inline in relay.
- In relay, add only what **earns** the scarce channel: operational learning, hooks, chronology—**not** a second copy of reference manuals.

---

## Disciplined initiative

**Try to understand future agents and aitools users**—per **Who “future agents” names** above: Claude Code + CLI agents, three OS families, today’s harness—without pretending we know next year’s model or surface. Then put **what matters** for them to succeed, in the **right** artifact (reference vs relay vs handoff).

**How to handle your own uncertainty:**

| Situation | What to do |
|-----------|------------|
| **Leaning yes**, not fully sure, and it is **only messaging** (light context, caveats, “might be relevant”) | **Include it.** Mark it as tentative if needed. Don’t let perfect certainty block a useful breadcrumb. |
| **Really not sure** (could mislead, wrong branch, needs a human call) | **Surface** it—Commander, incident, DTCC, or explicit question in handoff—not buried as confident fact. |

“Just messages” means low-cost additions (chat, marginal notes, short relay bullets). Heavy or risky claims still belong in **surfacing**, not in **leaning-yes** padding.

---

## Related terms

- **Surfacing duty** — `reference/glossary.json` → `surfacing duty`; `.claude/rules/incident-governance.md`
- **Handoff** — `shared/skills/handoff/SKILL.md` when work crosses session boundaries
- **Relay / OL-66** — `.aitools/channel/relay.md` (reading prompts, platform parity, “filter” disambiguation)

---

## Cross-references

- `reference/glossary.json` (term: **carry forward**)
- `reference/managed-file-deployment.md` — example of **technical** carry forward (relay → `AGENTS.md` managed deploy)
- `.aitools/channel/relay.md` — **Operational learning** and commander-facing channel

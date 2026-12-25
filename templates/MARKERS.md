# Protocol markers

One skill reads another skill's output by literal text, and the state table in `AGENTS.md` depends on a section title. These markers therefore stay literal, in English, whatever `project.languages.human` is. Every other word of an artifact is written in `project.languages.human`.

Identifiers are not translated either: `D-n`, `DT-nn`, rule IDs, domain names.

| Marker | Written by → read by |
|---|---|
| `## Reconciliation` | `breakdown` or `implement` → state table, `implement` |
| `## Acceptance criteria` | `breakdown` → `implement`, through `read_item` of the tracker adapter |
| `## Delivery dependencies` | `breakdown` → `implement`, `implement-multiple`, `deliver` |
| `Rastro-Publication:` | `breakdown` → tracker adapters for exact-card recovery |
| `reconciliation.md` | `reconcile` → `breakdown`, `implement`, `deliver` |
| `NOT VERIFIED` | `domain-context`, `audit` (the skill and its script), `implement`, `deliver` → every skill and the PR reader |
| `[HUMAN]` | `implement` (task) → `deliver` |
| `[no PR]` | `breakdown` → rulers |
| `## Context` | `domain-context` → `reconcile` |
| `Decided (<YYYY-MM-DD>):` | deliberation gate → `implement` |
| `- Continuous run,` | a confirmation gate in a continuous run → `deliver` |
| `Closes: human.`, `Closes: human or coordinator.` | the title line of every gate → the agent that answers it, the skills test |
| `By:` | every recorded answer, after the answer → `deliver`, `pre-commit` |
| `Way:` | `reconcile`, on each `D-n` → its gate, `implement`, `breakdown` |
| `Kind:` | `reconcile`, on each `D-n`, `decision`, `fact` or `action` → the groups of its gate |
| `In short:`, `Why it matters:` | `reconcile`, on each `D-n` → its gate |
| `VERDICT`, `I will edit:` | the agent, in `rulings.md`, before editing a test → the protected-test hooks, `deliver` |
| `- Golden path` | the golden-path review gate of `implement`, in `rulings.md` → `pre-commit`, `deliver` |
| `origin: init, conversation with` | `init`, in the walking skeleton intent → `breakdown`, `reconcile` |
| `D-n`, `DT-nn` | decision identifiers; stable once cited |
| `new` | `design-doc` or `init` → `reconcile`, `implement` |
| `changes` | `design-doc` → `reconcile`, `implement` |
| `exists` | `design-doc` → `reconcile` |
| `follows` | `reconcile` → `implement` |
| `extends` | `reconcile` → `breakdown`, `implement` |
| `contradicts` | `reconcile` → `implement` |
| `no golden path` | `reconcile` → `breakdown`, `implement` |

`new`, `changes` and `exists` tag the components of `## Code flows` in a design doc, and of `## Components` in the walking skeleton intent that `init` writes: `new` is a component that does not exist yet, `changes` is one that exists and this change edits, and `exists` is one that is reused without change.

The four golden-path tags classify a `new` or `changes` component against the golden path of its type, in the `architecture.golden_paths` folder.

An item without `## Reconciliation` is a hand-made item and gets a full reconciliation. That covers items written before the adopter installed rastro.

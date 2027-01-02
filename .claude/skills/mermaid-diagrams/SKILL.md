---
name: mermaid-diagrams
description: "Create, fix, or update Mermaid diagrams of architectures, codebases, concepts, processes, data models, and business plans, drawn from checked facts and rendered before delivery. Use when the user asks for a Mermaid diagram, edits a mermaid block or .mmd file, wants a diagram in Markdown (README, docs, PR, issue), or asks to diagram, map, or visualize a system, repo, request flow, schema, lifecycle, idea, business model, or roadmap without naming a tool. Use excalidraw-diagrams instead for a hand-drawn look or anything that names Excalidraw, and flint-chart-author when the picture plots a table of numbers (bar, line, scatter)."
---

# Mermaid diagrams

Every box and arrow is a claim about the subject. Collect the claims with their sources, draw only those, then look at the rendered picture.

## 1. Fix the question

Write the one sentence the diagram answers, such as "What happens to an order when the card is declined?". It sets the scope and becomes the caption.

- For a vague request ("diagram this repo"), use the default view in section 4, say which question you chose, and offer one or two others. Ask first only when the answer changes which sources you would read.
- One question per diagram, at one level of detail. Services and functions do not belong in the same picture.
- Aim for 5 to 12 nodes. Past 15, draw an overview plus one diagram per group, with the same names in each.
- If a table or a sentence says it better, write that and say why.

## 2. Choose the type from the question

| The reader asks | Type |
| --- | --- |
| What are the parts, and what connects them? | `flowchart` with subgraphs |
| What are the steps and decisions? | `flowchart`, with every branch of a decision labeled |
| Who sends what to whom, in what order? | `sequenceDiagram`, up to about 5 participants |
| What states can one thing be in, and what moves it? | `stateDiagram-v2` |
| What records exist, and how do they relate? | `erDiagram`, with keys and the fields under discussion |
| Which types implement or hold which? | `classDiagram`, with only the members that matter |
| What does this topic divide into? | `mindmap`, for a strict tree. With cross-links, `flowchart` with a verb on each edge |
| When does work happen? | `gantt` with real dates, `timeline` with only quarters or phases |
| Where do options sit on two scales? | `quadrantChart`. Positions are judgments, so say whose |
| Where does a total go? | `sankey-beta`, with known numbers that balance |

- Draw architecture, C4 levels included, as a `flowchart`. `C4Container` puts small labels on top of its own lines. `architecture-beta` has five icons and draws any other as a question mark.
- GitHub, GitLab, and editors run their own Mermaid version, often older than yours. A block that contains only `info` prints it. Until you know it, stay with the types above and avoid `A@{ shape: … }`.

## 3. Collect the facts

Before you write Mermaid, list every edge as `from | relation | to | source`.

- A source is a `file:line`, a config key, a passage in the user's material, or a document you opened. A folder name, or what such systems and businesses usually have, is not one. READMEs and old diagrams are leads to confirm.
- Never fill a gap with a plausible component, price, or date. If the gap matters, draw it with a dashed border or a dotted arrow, say in the label what is missing (`?`, `TBD`, "not stated"), and repeat it as a question under the diagram. In flowcharts, keep dashes for this meaning.
- Give arrows one meaning (calls, sends data to, pays) and state it in the caption. An import and the data it fetches point in opposite directions, so mixing the two makes a wrong diagram out of correct parts.

## 4. Subjects

The examples are invented. Copy the method, not the content.

### Architecture

Default view: the parts that deploy or fail separately, with their data stores and external systems.

- Read deployment config first: Terraform, Compose files, Kubernetes manifests, CI deploy jobs. Then find where the code builds its clients: base URLs, connection strings, queue names.
- A box runs or stores something; a library is not a box. A subgraph is a real boundary, such as an account, a network, or a team. "Backend" is not one.
- Point arrows from caller to callee and label them with what they do, plus the protocol when it matters. Draw a queue as its own node.
- Leave planned parts out, or mark them as planned. For a system that is not built yet, draw the user's design and put "proposed" in the caption.

```mermaid
flowchart TB
  customer(["Customer"])
  subgraph aws["shop-prod"]
    web["Web app<br/>Next.js on ECS"]
    api["Orders API<br/>Go on ECS"]
    db[("Orders DB<br/>RDS Postgres")]
    queue[["order-events<br/>SQS"]]
    worker["Email worker<br/>Lambda"]
    cache[("Redis ?<br/>in README, not in Terraform")]:::unknown
  end
  stripe["Stripe"]
  postmark["Postmark"]

  customer -->|"browses, HTTPS"| web
  web -->|"places order, REST"| api
  api -->|"charges card"| stripe
  api -->|"writes order"| db
  api -->|"publishes order.placed"| queue
  api -.-> cache
  queue -->|"triggers"| worker
  worker -->|"sends receipt"| postmark
  classDef unknown stroke-dasharray:5 5
```

*What does an order touch in production? The box is the AWS account. Arrows run from caller to callee. Open question: is Redis still in use?*

### Codebase

Default view: what the main entry point calls, reads, and writes.

- Start at real entry points (manifest scripts, routes, CLI commands, jobs) and follow imports and calls. A directory tree drawn as boxes is not a structure diagram.
- For structure, take edges from import statements or the language's own graph tool, and merge files into modules. Mark cycles; they are often why the user asked.
- For one path, draw a `sequenceDiagram` with files or classes as participants and real function names as messages. Include the error branch. For a data model, read migrations or the schema.
- Imports miss dependency injection, event handlers, route registration, queues, and plugins loaded by name. Read the code that registers them, and search for the topic name or config key to find the other end.
- Leave out tests, generated code, and modules that everything imports, and say so in the caption.

```text
from                relation            to                 source
routes/orders.ts    calls place(cart)   services/order.ts  routes/orders.ts:41
services/order.ts   inserts, "pending"  orders table       services/order.ts:88
services/order.ts   publishes           order.placed       services/order.ts:95
worker/fulfil.ts    subscribes to       order.placed       worker/fulfil.ts:12
worker/fulfil.ts    creates shipment    Carrier API        worker/fulfil.ts:57, no retry found
```

```mermaid
sequenceDiagram
  participant R as routes/orders.ts
  participant S as services/order.ts
  participant W as worker/fulfil.ts
  participant C as Carrier API
  R->>S: place(cart)
  Note over S: inserts order,<br/>status pending
  S-)W: order.placed
  W->>C: create shipment
  Note over W,C: no retry found in the code
```

*What does creating an order set off? The open arrowhead is an event. Open question: what happens when the carrier call fails?*

### Concept

Default view: one concrete case of the mechanism. A mindmap of its vocabulary does not show how it works.

- Write the three to six statements the diagram must make; each becomes an edge. Check the ones you are unsure of, and say whose version you drew if experts disagree.
- Let the shape of the idea choose the type: modes it moves between are states, an exchange is a sequence, causes and feedback are a flowchart with the loop drawn.
- Put a verb or a trigger on each edge, so that box, arrow, box reads as a true sentence.
- Show the case the concept exists for, usually the failure it prevents.

```mermaid
stateDiagram-v2
  state "Closed<br/>calls go through" as Closed
  state "Open<br/>calls fail at once" as Open
  state "Half-open<br/>one trial call" as HalfOpen
  [*] --> Closed
  Closed --> Open: 5 failures in 10 s
  Open --> HalfOpen: 30 s pass
  HalfOpen --> Closed: trial succeeds
  HalfOpen --> Open: trial fails
```

*How does a circuit breaker recover? The numbers are example settings.*

### Business plan

Default view: who pays whom, and for what.

- Use only the user's plan, deck, sheet, or answers. Without any, ask for them, or offer a skeleton in which every value is `TBD`. A typical industry figure reads as the user's own.
- Copy numbers with their currency and period, and keep targets apart from results: "target: 40 clinics".
- A plan needs several diagrams. Offer the ones its material supports: a roadmap (`gantt` or `timeline`), a sales funnel (`flowchart`), use of funds (`sankey-beta`), competitors (`quadrantChart`), or what must be true for the plan to work (`flowchart` from the goal down to its assumptions).

From "Clinics pay USD 149 a month. Two distributors refer them for 15% of first-year revenue. Patients book for free. We may charge insurers later":

```mermaid
flowchart TB
  dist["2 distributors"]
  clinic["Clinics"]
  product["Scheduling product"]
  patient["Patients"]
  insurer["Insurers, later"]:::unknown

  dist -->|"refer"| clinic
  clinic ==>|"USD 149 per month"| product
  product ==>|"15% of first-year revenue"| dist
  patient -->|"book for free"| product
  insurer -.->|"price TBD"| product
  classDef unknown stroke-dasharray:5 5
```

*Who pays whom? Thick arrows are money. Open question: what would insurers pay, and for what?*

## 5. Keep it readable

- **Direction:** a README column is about 800 px, and wider diagrams shrink with their text. Use `TB` by default, and `LR` only for chains of up to four boxes.
- **Labels:** a name plus one line of detail after `<br/>`, and one to four words on an edge.
- **Subgraph titles:** keep them short. An arrow that enters from above can run through a long one, most often on Mermaid 11.
- **Sequences:** put participants that talk most side by side, because a message that passes another lifeline gets a line through its text. Long participant names and notes spill out of their boxes, so split them with `<br/>` or use `Note over A,B`.
- **Crossed lines:** first remove edges that do not help answer the question, then declare nodes in reading order, then split the diagram. One logger or auth service linked to every box hides the rest.
- **Color:** leave the theme alone, because hosts switch between light and dark. If you set `fill`, set `stroke` and `color` too, and never let color be the only signal.

## 6. Syntax that goes wrong

Put every flowchart label in double quotes, edge labels and subgraph titles included: `api["GET /users/{id}"]`, `-->|"reads (cached)"|`, `subgraph prod["Prod (EU)"]`. That prevents most errors.

These render without an error, and the picture is wrong:

| You write | You get | Write |
| --- | --- | --- |
| `a["List<User>"]` | `List` | `List&lt;User&gt;`. In `classDiagram`, `List~User~` |
| `a["say "hi""]`, or `\"` | quotes lost, or backslashes | `#quot;hi#quot;` |
| `a---orders`, `a---xray` | a circle or cross line end, and a node `rders` or `ray` | `a --- orders` |
| a node with the id of its own subgraph | the node disappears | separate ids |
| `direction` in a subgraph, with an outside edge to an inner node | ignored | link to the subgraph id |
| `A->>B: PR #42 merged` | `PR` | `PR #35;42 merged` |
| `[*] --> In review` | two states | `state "In review" as review` |
| `;` in a state transition label | stray states | a comma |
| `+__init__()` in a class | bold `init` | `+\_\_init\_\_()` |
| `Retries (backoff)` in a mindmap | `backoff` | `r["Retries (backoff)"]` |
| `Phase 1: build :a, …` in a gantt | `Phase 1`, and later tasks move | `Phase 1#58; build :a, …` |
| `after` an unknown gantt id | the task starts today | the declared id |
| timeline periods above the first `section` | dropped | all periods in sections, or none |
| a dollar sign before a sankey value | 0 | the number only: `40` |

These stop the render:

- `end`, `graph`, `class`, or `style` as a flowchart id, and `end` as a sequence participant.
- `;` in a sequence message. Write `#59;`.
- A `%%` comment after code on the same line.
- A hyphen in a state id.
- In `erDiagram`, a relation with no label or an unquoted label of several words, a type with spaces, or `PK FK` without a comma.
- Unquoted names in `pie`, and unquoted parentheses in `quadrantChart`.
- A second root in a mindmap, a cycle in a sankey, or an unquoted `title:` that contains a colon.

## 7. Render and look

Render every diagram you deliver. `scripts/render.py`, next to this file, takes Markdown or `.mmd` files; save a diagram for a chat reply to a temporary `.mmd` file first.

```bash
python3 <skill-dir>/scripts/render.py docs/design.md -o <out-dir>
```

It prints `ok` or `FAIL` with the source line of each diagram, and warns when one is too wide. Use it instead of `mmdc` alone, which exits 0 on some syntax errors and saves a picture of the error, and which stops at the first bad block in a Markdown file without naming it. It needs Python 3 and Node.js. The first run downloads the Mermaid CLI, and a browser if Chrome is not installed.

`ok` means only that it parsed. Open each PNG and check:

1. Every node and edge in your fact list is there with its full label, and nothing extra.
2. Each arrow points the way its source says.
3. You can read every label without zooming in, and no line, border, or other label runs through it.
4. Someone who sees only the picture and its caption can answer the question from section 1.

Fix and render again until all four hold.

- If you set any color, check dark mode too: add `-- -t dark -b '#0d1117'`. Options after `--` go to `mmdc`.
- For a host on Mermaid 11, set `MERMAID_CLI=@mermaid-js/mermaid-cli@11`.
- Do not send the user's diagram to a hosted renderer such as mermaid.ink or kroki.io unless they agree.
- If you cannot render, say so in your reply.

## 8. Deliver

- Put a fenced `mermaid` block in the document the user named, or in your reply. A terminal shows it as source, so there also give the path of the PNG.
- Below it, write the caption: the question, what the arrows and line styles mean, and what you left out. Then list the sources that matter and the open questions.
- To update a diagram, keep its ids, order, and style, so that the diff shows only what the facts changed.

# Event Storming — Deep Reference

## Origins

Alberto Brandolini invented Event Storming in 2012. The canonical book is **"Introducing EventStorming"** (Brandolini, Leanpub — still evolving). Official site: [eventstorming.com](https://www.eventstorming.com/). Notation cheat sheet: [ddd-crew/eventstorming-glossary-cheat-sheet](https://github.com/ddd-crew/eventstorming-glossary-cheat-sheet).

---

## The Three Variants

Event Storming has three flavors operating at different levels of abstraction. They are a **progression, not alternatives** — each builds on the prior.

### Big Picture Event Storming (Strategic Level)

**Purpose:** Explore an entire business domain in a short amount of time. Capture how the business works. Surface organizational problems, pain points, and bounded context candidates.

**Scope:** Full system or value stream. No software design decisions made here.

**Participants:** 5–20 people — mix of domain experts, product owners, developers, business stakeholders. Anyone who can ask or answer key questions.

**Duration:** 4–8 hours (can span 2 days for large organizations).

**Output:** Shared domain timeline, identified pivotal events, hotspots, candidate bounded contexts.

**When to use:**
- Starting a new project with unclear scope
- Modernizing a legacy system (understand what's there before redesigning)
- Aligning cross-team understanding
- Discovering subdomains and bounded context candidates

### Process Level Event Storming (Design Level)

**Purpose:** Deep-dive into a single business process or workflow. Shifts from "what is happening" to "how we'd like it to work." Introduces commands, read models, policies, external systems.

**Scope:** One end-to-end process within an identified context.

**Participants:** 4–8 people — developers + product owner + 1–2 domain experts.

**Duration:** 2–4 hours.

**Output:** Detailed process flow with commands, actors, policies, read models, external systems. Basis for implementation planning.

**When to use:**
- After Big Picture identified a process worth focusing on
- Before building or refactoring a specific workflow

### Software Design Level (Implementation Level)

**Purpose:** Model the software system itself at a technical level. Creates a model that maps 1:1 to code. Aggregates, entities, value objects, and bounded context internals all defined here.

**Scope:** Single bounded context internals.

**Participants:** Developers only, or developers + tech lead. Domain experts can be present for clarification.

**Duration:** 2–4 hours per context.

**Output:** Aggregate boundaries, commands, domain events, policies/sagas, read models — ready to be encoded.

**When to use:**
- After Process Level identified what to build
- When designing or refactoring microservices
- Aligning the team on architecture before coding

---

## Complete Sticky Note Notation

| Color | Element | Format | Notes |
|---|---|---|---|
| **Orange** | Domain Event | Rectangle | Past tense, e.g. "Order Placed" |
| **Blue** | Command | Rectangle | Imperative, e.g. "Place Order" |
| **Yellow (large)** | Aggregate | Rectangle | The consistency boundary |
| **Yellow (small)** | Actor / User | Small square, corner of command | Person, role, or system persona |
| **Lilac / Light purple** | Policy / Business Rule | Rectangle | "WHEN event THEN command" |
| **Pink** | External System | Rectangle | Also used for bounded context labels at boundaries |
| **Green** | Read Model / View | Rectangle | Query side of CQRS |
| **Red / Hot pink** | Hotspot | Rectangle, slightly rotated | Conflicts, questions, unknowns, pain points |
| **White** | Notes / UI sketches | Freeform | UI wireframes at Software Design Level |

**Dual use of pink:** At Process Level, a pink sticky between command and event means "handled by an external system." At Big Picture Level, a pink sticky at a boundary line labels the bounded context name. Context distinguishes them.

---

## The Five Steps (Process Level Detail)

### Step 1: Domain Event Discovery

Start here. Ask: **"What happened?"**

- Write domain events on orange stickies, **past tense** ("Order Confirmed", not "Confirm Order")
- Place left to right in rough chronological order
- Flood the wall first — don't filter
- Include happy path AND edge cases, failures, compensations
- Avoid CRUD events ("User Created") — prefer meaningful business events ("Customer Registered")
- Duplicate events with different terminology are a **signal of a language boundary**, not a mistake — do not merge immediately

**Chaotic exploration phase:** The first 5–15 minutes should feel chaotic. Get moving quickly rather than over-explaining. When the rate of new stickies slows dramatically, move on. Don't block questionable events — let others respond, the discussion is valuable.

### Step 2: Command Identification

Ask: **"Why did this happen? Who triggered it?"**

- Blue stickies for commands (imperative: "Place Order")
- Each domain event has a command that caused it — pair them
- Commands come from: actors (users), external systems, or time-based triggers (scheduler)
- Pair actors (small yellow) with commands to show who initiates what

### Step 3: Aggregate Definition

Ask: **"What business concept owns this behavior?"**

- Large yellow stickies for aggregates — the thing that receives the command and produces the event
- Group related commands + events under their aggregate
- An aggregate enforces a business invariant
- Keep aggregates small

**Aggregate identification heuristic:** Could these commands succeed or fail independently? If yes, they likely belong to different aggregates.

### Step 4: Policy Documentation

Ask: **"What happens automatically when an event occurs?"**

- Lilac stickies for reactive policies
- Format: **WHEN [event] THEN [command]**
- Example: WHEN "Payment Received" THEN "Trigger Fulfillment"
- Policies can trigger commands in the same context or cross-context (integration events)
- Long-running processes (sagas/process managers) are collections of related policies

### Step 5: Bounded Context Delimitation

Ask: **"Where does the language or responsibility change?"**

- **Signals of a boundary:** ubiquitous language shift, pivotal events, swimlanes (parallel streams), ownership changes, external system crossings
- Draw blue painter's tape vertically to mark boundaries
- Name the context on a pink sticky
- Create a context map showing how contexts communicate

---

## Advanced Facilitation

### Imposing Structure (Sorting Phase)

After chaotic exploration, take control to impose structure:

1. **Identify 4–5 Pivotal Events** — major state transitions that mark business phase transitions (e.g., "Order Placed", "Payment Confirmed", "Shipped"). Use as timeline anchors.
2. **Enforce chronological order.** Events left of pivotal events happened before them.
3. **Introduce swimlanes** with horizontal blue painter's tape for parallel event streams.
4. **Use vertical blue painter's tape** to mark emerging subdomain boundaries.
5. **Remove duplicate events** but preserve those with different terminology — they mark language boundaries.

### Hotspots: Defer, Classify, Assign

**During active modeling:** When a conflict or question arises, place a hotspot and keep moving. Never let a hotspot derail the session. This is the whole point of the red sticky.

**After sections:** Pause to classify accumulated hotspots:
- (a) Resolvable in the room right now
- (b) Requires investigation outside the room
- (c) Architectural risk affecting areas not yet modeled

Assign owners for post-session investigation. Distribute red stickies at multiple points along the wall from the start.

**Key insight:** Start with more hotspots, not fewer. It's easier to close a simple hotspot than recover from a session that derailed because someone pretended to know something they didn't.

### Room Setup

- **Physical:** Long paper roll on wall (minimum 8 meters for Big Picture). No tables between people and the wall — tables cause disengagement. Stickies and markers at multiple stations along the wall, not just one.
- **Remote:** Miro or Mural on an infinite canvas. Requires a onboarding session so everyone can use the tool. Two screens for the facilitator. Pre-populate the canvas with color guides and templates. Shorter sessions (90–120 min) with more breaks. Time-box more aggressively than in-person.

### Common Facilitation Pitfalls

1. **Using arrows for feedback loops** — arrows prevent moving stickies later. Model loops with duplicate stickies placed at different points in the flow.
2. **Custom sticky colors beyond the standard set** — each extra color is cognitive overhead.
3. **Treating the session output as a final design** — Event Storming is a starting point, not a specification.
4. **Pushing design too far** — Brandolini's "two techie mistakes": (a) Big Design Up Front, spending more time designing than building; (b) leading with DDD jargon that confuses non-practitioners.
5. **Consensus-seeking over exploration** — trying to reach agreement on every sticky kills momentum. Record disagreement with hotspots.
6. **Insufficient space** — limited wall space unconsciously constrains thinking.

### Who to Invite

Every participant should either be able to ask a question that matters or answer one that others can't.
- **Big Picture:** 5–20 people. Mix business + tech. People who know the questions (devs) + people who know the answers (domain experts).
- **Process Level:** 4–8 people. Product owner + developers + 1–2 domain experts.
- **Software Design:** Developers + architect. Optional: product owner for domain clarification.

---

## Workshop Output

After a successful Event Storming session:

1. **A timeline of domain events** across the system
2. **Command-aggregate-event triplets** — the building blocks of the model
3. **Policies** — the automation and business rules
4. **Bounded context boundaries** — where the model splits
5. **A context map** — how contexts relate and integrate
6. **Hotspots** — known unknowns to resolve before implementation
7. **Ubiquitous Language** — shared vocabulary, often written up as a glossary

---

## From Event Storming to Code

### Deriving Aggregates

1. At Design Level, lay out command → event pairs
2. Ask: "What state needs to exist to validate this command and produce this event?"
3. Group commands and events that share consistency requirements
4. The aggregate name is typically the central noun ("Order", "Shipment", "Account")
5. Aggregates enforce invariants — if two events must never happen out of order, the aggregate is what enforces it

### How Policies Map to Sagas / Process Managers

| Policy Characteristic | Maps To |
|---|---|
| Simple, synchronous, within one aggregate | Domain Service or Aggregate method |
| Spans multiple aggregates, same transaction is unacceptable | Saga (choreography) |
| Long-running, needs compensation on failure | Process Manager (orchestration) |
| Automated workflow across bounded contexts | Process Manager |

**Choreography (Saga):** Services react to each other's events autonomously. Decentralized, resilient, no single point of failure. Best for simple (2–3 step) flows. Risk: process logic is spread across services, difficult to debug holistically.

**Orchestration (Process Manager):** A central orchestrator sends commands to each participant service. Centralized control and visibility, simpler compensation logic. Best for complex multi-step processes. Risk: orchestrator becomes a bottleneck.

**Compensating transactions:** Sagas handle failures through compensation, not rollback. Each step has a corresponding compensating action (Reserve inventory → Release inventory; Charge payment → Refund payment). Both sagas and compensating actions must be **idempotent** (may execute multiple times due to retries).

### Event Storming → Event Sourcing

Event Storming and Event Sourcing share a language but are independent choices:
- Every orange sticky in a Design Level session is a **candidate event type** in an event-sourced system
- Aggregates identified in Event Storming become aggregate roots in event sourcing
- The command → aggregate → event chain is exactly the write-side of a CQRS/ES system
- Read models (green) become event-sourced projections (CQRS read side)

**Important distinction:** Domain Events are a modeling concept. Event Sourcing is a persistence strategy. You can have domain events without event sourcing.

### Mapping to DDD Building Blocks

| Event Storming Output | DDD Concept |
|---|---|
| Orange stickies (events) | Domain Events |
| Blue stickies (commands) | Command handlers / Application Services |
| Yellow stickies (aggregates) | Aggregate Roots |
| Bounded context boundary | Bounded Context |
| Policy (WHEN...THEN) | Domain Event Handler / Saga / Process Manager |
| External system (pink) | ACL (Anticorruption Layer) |
| Actor + command | Application Service input |
| Read model (green) | CQRS query / projection |

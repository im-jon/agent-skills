# DDD Blue Book Concepts — Deep Reference

## Strategic Design

### Bounded Context

A boundary within which a domain model is consistent and the Ubiquitous Language has precise meaning. Every term means exactly one thing; every concept is expressed consistently. Bounded contexts are **solution-space** concepts (how we model it), while subdomains are **problem-space** concepts (what exists in the domain). They do not map 1:1.

#### Heuristics for Identifying Bounded Context Boundaries

**1. Linguistic boundary (strongest signal)**
- **Homonyms**: same word meaning different things to different people. "Account" in billing vs. authentication — that's a boundary.
- **Synonyms**: different words for the same concept across teams signal separate models.
- When the Ubiquitous Language shifts, a boundary is nearby.

**2. Organizational structure (Conway's Law)**
- Software architecture mirrors team communication structure.
- Bounded contexts should align with team ownership. One team = one context. Two teams coordinating to change a single context = likely wrong boundary.
- **Inverse Conway Maneuver**: deliberately structure teams around the desired bounded contexts.

**3. Pivotal events (from Event Storming)**
- Pivotal events — major state transitions ("Order Placed", "Payment Confirmed", "Order Shipped") — often mark context boundaries. What happens before a pivotal event typically belongs to a different context than what happens after.

**4. Transactional boundaries**
- Do these two concepts ever need to be updated in the same transaction? If not, they may belong to different contexts.

**5. Life cycle analysis**
- Trace the lifecycle of key entities. If an entity goes through radically different phases with different rules, those phases may be different contexts. "Product" in catalog context (description/SEO) vs. "Product" in fulfillment context (weight/warehouse location).

**6. Business capability mapping**
- Capabilities that change together belong together. Capabilities with distinct change drivers belong in different contexts.

#### When to Split vs. Keep Together

**Split when:**
- Persistent language conflicts exist — same term means different things
- Different change drivers (one area changes daily, another yearly)
- Different teams with no shared goals
- Splitting reduces model friction (fewer compromises in the model)

**Keep together when:**
- Splitting would move complexity into inter-context communication
- Strong transactional consistency needs exist
- Same team owns both and they genuinely collaborate

**Warning:** Over-splitting creates distributed monoliths. Every split costs a new integration point and deployment unit. One trading system had 20 bounded contexts for a single domain, causing massive duplication. Revisit boundaries regularly — they evolve.

#### Bounded Context Canvas (Practical Tool)
The DDD Crew's Bounded Context Canvas structures each context: Name/Purpose, Strategic Classification, Public Interface (inbound/outbound), Dependencies, Ubiquitous Language glossary.

#### Bounded Context ≠ Microservice
A microservice IS a bounded context, but a bounded context does NOT have to be a microservice. The correct progression:
1. Start with a **modular monolith** (each module = one bounded context)
2. Enforce module boundaries via namespace/package discipline
3. Extract to separate services only when there's operational evidence: different scaling needs, different deployment cadence, team independence at scale

---

### Ubiquitous Language

The shared language between domain experts and developers, used in conversations AND in code. Model names, method names, variable names must all reflect the language. If experts say "fulfill an order," the code should say `order.Fulfill()`, not `order.SetStatus("fulfilled")`. Evolves as understanding deepens — a language shift often signals a model refinement breakthrough.

---

### Context Map

A diagram showing all bounded contexts and their integration relationships. Direction of arrows shows upstream (U) → downstream (D). Upstream contexts influence downstream contexts. Drawing one — even roughly — surfaces misunderstandings early. Keep it updated as the system evolves.

#### Context Map Drawing Steps
1. List all bounded contexts (ovals or boxes)
2. Draw directed edges between contexts that integrate
3. Label each edge U (upstream) / D (downstream)
4. Label the pattern on the relationship (ACL, OHS, Conformist, etc.)
5. Annotate with team names — context maps are also org charts
6. Include the Big Ball of Mud if it exists

#### All 9 Context Map Patterns

**Open Host Service (OHS)**
The upstream exposes capabilities as a well-documented, stable set of services/APIs opened broadly for all downstream consumers. Designed to serve many consumers without one-off customizations. The upstream holds power but takes responsibility for clear documentation and backward compatibility.
- *Use when:* An upstream context serves many downstream consumers and must maintain a clean, versioned interface. Platform services, internal APIs.
- *Example:* A Payment Service provides an Open Host API for payment initiation, status checking, refunds.

**Published Language (PL)**
A well-documented, shared language (schema/format) used as the exchange medium. Often paired with OHS: OHS defines the service, Published Language defines the message format.
- *Examples:* JSON schemas, Protobuf, Avro, iCal, GraphQL schemas.
- *Use when:* A common format enables independent evolution and supports many consumers.

**Partnership**
Two bounded contexts with mutual dependency — they succeed or fail together. Both teams must coordinate on changes. Neither can act unilaterally.
- *Use when:* Two teams have tightly interdependent delivery goals and must ship together frequently.
- *Warning:* High coordination overhead. Often a sign the boundary is wrong. Should be a temporary state while a better boundary is found.

**Shared Kernel**
A subset of the domain model (code and data) shared between two or more contexts. Neither team can change it without consulting the other. Continuous integration of the shared kernel is required.
- *Use when:* Duplication would be too costly and the contexts are close siblings with stable shared concepts.
- *Warning:* High coupling. Keep the kernel as small as possible.
- *Examples:* Shared identity/user concept, shared value objects like Money or DateRange.

**Separate Ways**
No significant relationship. Two contexts address orthogonal concerns with no data exchange. Integration cost exceeds value.
- *Use when:* Completely unrelated capabilities, no data exchange, or teams cannot collaborate effectively.

**Customer/Supplier**
The upstream (Supplier) has power but acknowledges the downstream (Customer) and commits to meeting its needs. Downstream defines acceptance tests that validate the upstream's interface; upstream plans with these tests in mind.
- *Use when:* Both teams are in the same organization and can negotiate. The upstream has power but is willing to serve downstream needs.

**Conformist**
The downstream conforms entirely to the upstream model, accepting it as-is, with no translation. The upstream has no motivation to accommodate downstream needs.
- *Use when:* The upstream is a third party that cannot or will not change for you, and the cost of translation (ACL) isn't justified.
- *Tradeoff:* Eliminates translation complexity at the cost of model purity. Downstream's ubiquitous language gets contaminated by upstream concepts.
- *Warning:* If the upstream model is poor or contradicts your domain language, conforming corrupts your model. Prefer ACL.

**Anticorruption Layer (ACL)**
A translation layer that converts the upstream's model into the downstream's own model. The downstream maintains a clean domain model; the ACL translates at the seam. Implemented with Facade + Adapter + Translator patterns.
- *Use when:* Integrating with legacy systems, third parties with poor models, or any upstream whose concepts would contaminate your domain model.
- *Example:* Migrating from a legacy monolith — the new service uses an ACL to interact with the old API, translating the old model into new domain language. The ACL is retired once migration is complete.

**Big Ball of Mud**
Not a pattern to choose — a reality to document. A system so poorly structured that no coherent model is discernible. Acknowledging it on the context map helps decide where to apply ACLs and prioritize extraction. Use Strangler Fig + ACL to migrate incrementally.

---

### Subdomains

**Core Domain** — Where competitive advantage lives. Unique to this business, cannot be bought off-the-shelf, complex and ever-evolving. Your best developers, full DDD treatment. Ask: "If a competitor implemented this, would it erode our advantage?"
- *Examples:* E-commerce recommendation engine with proprietary ranking, ride-sharing surge pricing logic, fintech fraud detection model.

**Supporting Subdomain** — Necessary for the core to function but not where competitive advantage lives. Custom-built but not the crown jewel.
- *Examples:* Inventory management, order fulfillment workflows, transaction reconciliation.

**Generic Subdomain** — Solved commodity problem. Buy or use off-the-shelf. No advantage from building it yourself.
- *Examples:* Authentication/identity (Auth0, Okta), email delivery (SendGrid), PDF generation, accounting.
- *Key test:* Does a good off-the-shelf solution exist? If yes, it's likely generic.

**Important:** Classification is context-dependent. Payments at an e-commerce company = supporting subdomain (use Stripe). Payments at Stripe = core domain. Search at a regular SaaS = generic. Search at Google = core.

---

### Distillation (Highlighting the Core Domain)

The process of identifying the core domain, isolating it, clarifying it, and making it explicit. Answers: "What is the essence of this system that makes it worth building?"

**Domain Vision Statement** — A short (1-page max, ideally a few sentences) description of the core domain and its value proposition. Write early; revise as understanding deepens.
- Describes what makes this system strategically unique
- Can be understood by non-technical stakeholders
- Narrow — not a system description, it's a statement of essence
- Structure: "The [System] enables [users] to [unique capability] by [distinctive mechanism], which [competitive outcome] for [business]."

**Highlighted Core** — Explicitly mark which parts of the domain model are core in documentation, diagrams, or code annotations. Keeps the team focused on what matters.

**Cohesive Mechanisms** — Separate generic technical subdomains (algorithms, utilities) into their own modules to keep the core domain clean. If your core has PDF generation mixed with your pricing algorithm, you've contaminated the core.

**Segregated Core** — Refactoring pattern: explicitly separate core domain code from supporting and generic code into distinct modules/packages/namespaces.

**Practical distillation steps:**
1. Identify all subdomains
2. Classify each (forces hard prioritization conversations)
3. Write the Domain Vision Statement — if you can't articulate the core in a paragraph, you don't understand it yet
4. Mark core components explicitly in the codebase
5. For generic subdomains: identify off-the-shelf replacements
6. Assign your best developers to core subdomains

---

## Tactical Patterns (Building Blocks)

### Entity

An object defined by continuity and identity — it has a lifecycle. Identity persists even when attributes change. Compare by identity (ID), not by value.
- *Examples:* Order, Customer, Product

### Value Object

An object defined entirely by its attributes — no identity, no lifecycle. Immutable by design. Compare by value (two `Money(100, USD)` are equal). Replace, don't mutate.
- *Examples:* Money, Address, DateRange, Email, PhoneNumber, OrderId (typed IDs)

**Primitive Obsession**: using raw types (`string`, `int`, `Guid`) to represent domain concepts. The fix is value objects. Signals: validation logic scattered across services, methods like `CreateOrder(string customerId, string productId, decimal price)` where all parameters are indistinguishable.

**When to use value objects instead of primitives:**
- Type has constraints or validation (email, phone, money, percentage)
- Type has domain-specific behavior (Money with Add, currency conversion)
- Confusion between types would be a bug (OrderId vs CustomerId)

### Aggregate

A cluster of entities and value objects with a single root (the Aggregate Root) that is the only entry point.

**Vaughn Vernon's Four Rules (from "Implementing Domain-Driven Design"):**

1. **Protect True Invariants Within Consistency Boundaries** — The aggregate is the transactional unit. In a single transaction, modify at most one aggregate instance. An invariant is a business rule that must always be consistent ("order total must equal sum of line item subtotals").

2. **Design Small Aggregates** — Start with one entity (the root) and add only what is required to protect invariants. Ask: "Does this other thing *have to change together with the root to satisfy a business rule*?" If not, it doesn't belong inside.

3. **Reference Other Aggregates Only by Identity** — Never hold a direct object reference to another aggregate — hold only its ID. Pass dependent objects as arguments to domain methods, fetched ahead of time by the application service.

4. **Use Eventual Consistency Outside the Boundary** — When a business rule spans multiple aggregates, it does not need to be enforced in one transaction. One aggregate raises a domain event; an event handler (in a separate transaction) updates the other. Key question: "If this rule is violated for some seconds or minutes, does that constitute a real business problem?"

**Finding aggregate boundaries:**
- **Invariant analysis**: group objects that must change together for a business rule to hold
- **Deletion test**: if you delete the root, should everything inside it disappear? If yes, they belong inside
- **Lifecycle dependency**: if B loses meaning when A is deleted (`LineItem` without its `Order`), B is inside A's boundary

**Common mistakes:**
- **God Aggregate**: pulling in everything that feels "related." Result: lock contention, slow tests, forced loading of unneeded data.
- **Anemic Aggregate**: only getters/setters, behavior in services. Fix: move behavior into the aggregate.

### Aggregate Root

The entity that is the gateway to the aggregate. Has a global identity, enforces all invariants, raises domain events. Named as the central concept (Order, not OrderWithItems).

### Domain Event

A record of something that happened in the domain, stated in the past tense. Immutable facts ("OrderPlaced", "PaymentReceived", "InventoryDepleted"). Raised by the aggregate root.

**When to raise:**
- Something significant happened that other parts of the system need to react to
- A domain expert would care about this fact
- You need to decouple the primary change from its side effects
- You want eventual consistency between aggregates

**When NOT to raise:**
- The change is purely technical/infrastructural
- The "event" is just a change notification with no domain meaning
- Over-eventing: publishing an event for every property change

**Naming conventions:**
- Past tense noun + verb: `OrderPlaced`, `PaymentFailed`, `StockDepleted`
- Specific over generic: `OrderShipped` over `OrderStatusChanged`
- Domain expert language: expressible to a business person

**Domain Event vs Integration Event:**

| | Domain Event | Integration Event |
|---|---|---|
| Scope | Within a single bounded context | Crosses bounded context boundary |
| Transport | In-process (in-memory bus) | Message broker (Kafka, RabbitMQ, etc.) |
| Timing | Raised synchronously during aggregate changes | Published async after transaction commits |
| Payload | Rich domain context | Minimal, stable public contract — treat as a public API |
| Durability | Not persisted (unless outbox) | Must be reliably delivered |

A domain event handler typically translates a domain event into an integration event. Sequence: aggregate raises `OrderPlaced` domain event → handler writes to outbox → outbox processor publishes `OrderPlacedIntegrationEvent` to broker.

**Outbox Pattern for reliable publishing:** In the same database transaction that saves the aggregate, write the event to an `OutboxMessages` table. A background worker polls the table, publishes each event to the broker, marks it processed. Prevents the dual-write problem. Requires consumers to be idempotent (at-least-once delivery).

### Domain Service

A stateless operation that doesn't naturally belong on any entity or value object. Operates on multiple domain objects with no natural "owner." Expressed in the ubiquitous language.

- *Examples:* `TransferFundsService`, `ShippingCostCalculator`
- Should be the **exception**, not the default. The default home for domain logic is the aggregate.

**Service placement heuristic:**
1. Can this logic live on an entity or value object? → Put it there first
2. Does this require coordination of multiple domain objects with no natural owner? → Domain service
3. Is this a use case workflow (fetch, call, save, emit)? → Application service
4. Is this a technical concern (I/O, external API)? → Infrastructure service

**Key test:** Domain service logic is expressible in the ubiquitous language; application service logic is not (it's orchestration).

### Repository

An abstraction over persistence for aggregates. One repository per aggregate root. Interface in the domain layer, implementation in infrastructure. Define domain-meaningful methods (`FindPendingOrders()`), not generic CRUD (`Find(predicate)`).

**Anti-pattern:** Generic `IRepository<T>` with standard CRUD. This leaks query concerns into callers. On the CQRS query side, don't use repositories at all — use dedicated query objects.

### Factory

Encapsulates complex object creation. Use when constructor logic is too complex or when creation requires knowledge the object shouldn't have. Ensures invariants are satisfied from the moment of creation. Can be a method on the aggregate root or a standalone factory class.

### Application Service

Orchestrates a use case: loads aggregate via repository, calls domain behavior, saves, publishes events. Thin — no business logic. If you find yourself writing an `if` that makes a business decision in an application service, that logic belongs in the domain.

### Specification Pattern

Encapsulates a business rule into a named, reusable, composable object. Three uses:
1. **In-memory validation**: check whether a domain object satisfies a rule
2. **Repository querying**: pass a specification to filter database results
3. **Construction-to-order**: describe what a new object should look like

Specifications compose with Boolean logic: `spec1.And(spec2).And(spec3)`.

**Use when:** The business rule is complex and appears in multiple places, needs to be combined with other rules, or is named in the ubiquitous language ("Active Customer", "Eligible for Promotion").

**In CQRS systems:** Specifications are most valuable for command-side validation. For reads, use tailored projections instead.

---

## Key Heuristics from Evans

- **"Deep models"** — Real insight comes not from the first model but from iterative refinement as understanding deepens.
- **"Supple design"** — Good designs make intent clear and allow future change: side-effect-free functions, closure of operations.
- **"Breakthrough refactoring"** — Sometimes a key insight leads to a model transformation that makes everything simpler.
- **Distillation** — Identify the Core Domain and make it explicit. Separate core from supporting/generic.
- **Don't include domain experts only on paper** — The ubiquitous language cannot emerge without the people who actually speak it.

---

## Strategic Design in Practice

### Greenfield Projects

1. **Big Picture Event Storming** — Workshop with all stakeholders, map domain events across the whole system, identify pivotal events and bounded context candidates
2. **Identify and classify subdomains** — Core, supporting, generic
3. **Draw the initial context map** — Identify relationships, label with patterns
4. **Write the Domain Vision Statement**
5. **Start with a modular monolith** — Extract to microservices only when operational evidence demands it

### Legacy / Strangler Fig

1. **Acknowledge the Big Ball of Mud** on the context map
2. **Use Event Storming** on the existing system to find natural domain boundaries even if the code ignores them
3. **Extract generic subdomains first** — least risky, builds migration muscle
4. **Put ACL on the new context's side** to translate legacy model
5. **Route traffic incrementally** via feature flags or API gateway
6. **Retire ACLs as a tracked debt** once migration is complete

# DDD-Adjacent Concepts

## Event Sourcing

### What It Is vs. State-Based Persistence

Event sourcing stores an immutable, append-only sequence of events rather than the current state. Current state is derived by replaying events from inception (or from the latest snapshot).

| | CRUD | Event Sourcing |
|---|---|---|
| Stored | Current state only | Complete sequence of events |
| History | Lost on update | Inherent, immutable |
| Querying | Straightforward | Requires projections |
| Audit trail | Extra infrastructure | Built-in |
| Complexity | Low | High |

### Core Concepts

**Append-only event store:** Events are never updated or deleted; only appended. Each aggregate has its own stream, identified by aggregate ID + version number (for optimistic concurrency).

**Snapshots:** A full-state capture at a point in time, used to avoid replaying thousands of events. Reconstruct by: load snapshot → replay only events after it.

**Projections / Read Models:** Consume event streams and produce read-optimized materialized views. Multiple projections can exist for the same stream. They can be rebuilt from scratch by replaying all events — powerful for schema migrations and adding new views of historical data.

### How It Works with DDD Aggregates

```
Command → Aggregate.Handle() → produces domain event objects (no state mutation yet)
                             → Apply(event) → mutates state
                             → events appended to aggregate's stream in repository

State reconstruction: load stream → create blank aggregate → apply all events in sequence
```

### When to Use

**Use when:**
- Audit trails are a primary business requirement (finance, healthcare, compliance)
- Temporal queries matter ("what was the state at date Y?")
- Multiple read model formats are needed
- Debugging via replay is valuable
- The domain is inherently event-driven

**Do NOT use when:**
- The system is simple CRUD
- The domain has no meaningful state transitions
- The team lacks experience with the pattern
- "Read your own writes" consistency is critical and complex to solve
- Entities accumulate thousands of events without snapshot planning
- Ad-hoc queries dominate (projections make arbitrary queries complex)

**Martin Fowler:** "A well-done CRUD is much better than a poorly done event sourcing."

### Pitfalls

**Schema evolution (the hardest problem):**
- **Upcasting:** middleware transforms old event JSON to new format at read time, chained (v1 → v2 → v3), without modifying stored data
- **Versioned event types:** introduce `OrderPlaced_v2` while keeping old handlers
- **Dual publish:** temporarily publish both old and new schemas during consumer migration
- Never change the meaning of an existing event type

**Other pitfalls:**
- Over-granular events (technical, not domain-meaningful) — every property change as a separate event
- Not separating domain events from integration events
- Assuming eventual consistency everywhere — event sourcing does not require it on the write side
- Treating projections as real-time instead of eventually consistent

### Event Sourcing ≠ Event Storming, but they align

Every orange sticky in an Event Storming Design Level session is a candidate event type in an event-sourced system. The command → aggregate → event chain from Event Storming IS the write-side of CQRS/ES. **They are independent choices** — you can have domain events without event sourcing.

---

## CQRS (Command Query Responsibility Segregation)

### Greg Young's Original Definition (2010)

CQRS is "simply the creation of two objects where there was previously only one. The separation occurs based upon whether the methods are a command or a query." Built on Bertrand Meyer's CQS principle (methods are either commands or queries, never both), lifted to the service/object level.

**The actual goal of CQRS is representing the same data using multiple models** — not scalability, not availability per se.

### When to Use — and When NOT To

**Martin Fowler (blunt):** "For most systems CQRS adds risky complexity." Applied to the wrong domain, CQRS "will add complexity, thus reducing productivity and increasing risk."

**Use CQRS when:**
- The domain is complex and read/write shapes diverge significantly
- Read and write loads need to scale independently
- You are using Event Sourcing (CQRS is nearly required to make ES queryable)
- Different teams own read and write paths

**Use CRUD when:**
- Domain is simple; read/write shapes overlap
- Team lacks CQRS experience
- Scalability is not yet a problem

### CQRS Without Event Sourcing

These are independent patterns. CQRS does NOT require Event Sourcing. Implementation options without ES:
1. **Logical separation only:** same database, different object models for reads and writes — no eventual consistency
2. **Database views:** read model is a view, always consistent with write side
3. **Separate read store:** dedicated denormalized database updated async or sync

**Key insight (Vladik Khononov):** Commands can safely return data. Requiring callers to poll a read model after a command adds accidental complexity for no architectural benefit. This is dogma, not a design principle.

### Common CQRS Mistakes

1. Applying it to every bounded context regardless of complexity
2. Conflating CQRS with Event Sourcing — they are separate choices
3. Making commands fire-and-forget by dogma
4. Starting with two separate databases on day one
5. Treating CQRS as a scalability pattern rather than a multiple-models pattern

---

## Hexagonal Architecture (Ports & Adapters)

Introduced by Alistair Cockburn. The domain model is at the center with zero dependencies on frameworks, databases, or UI. Everything external connects through **ports** (interfaces) and **adapters** (implementations).

### Structure

```
         [REST controller]    [CLI]    [Message consumer]
                  |             |              |
              Primary Ports (interfaces driving the core)
                  |
         [Application Core]
         Domain Model + Application Services
                  |
              Secondary Ports (interfaces the core uses)
                  |
         [SQL Adapter]    [Email Adapter]    [API Adapter]
```

**Primary (driving) ports:** Entry points for external actors (REST, CLI, message consumer) — they call into the application core.

**Secondary (driven) ports:** Interfaces the core calls to access infrastructure (IOrderRepository, IEmailSender) — defined in Domain/Application, implemented in Infrastructure.

### How It Complements DDD

- Enforces the DDD principle that the domain model has no infrastructure dependencies
- Repository interfaces are secondary ports: defined in domain, implemented in infrastructure
- The domain is fully testable in isolation using in-memory adapters
- Each bounded context is its own hexagon with well-defined ports for cross-context communication
- Technology independence: swapping the database requires only changing the adapter, not the domain

---

## Domain Storytelling

A collaborative modeling technique (Stefan Hofer, Henning Schwentner) where domain experts narrate stories about their work in a **pictographic language**: actors, work objects, activities, sequence numbers.

Stories are **concrete examples** of specific business processes (not abstract flows). The language has no symbols for conditionals — variations are separate stories. Misunderstandings surface immediately as the diagram is drawn in real time.

**DDD connection:** actors/work objects/activities become candidates for entities, value objects, domain events, services. Different meanings for the same term across stories signal bounded context boundaries.

### Domain Storytelling vs. Event Storming

| | Domain Storytelling | Event Storming |
|---|---|---|
| Focus | Actors, activities, objects | Events, commands, aggregates, policies |
| Medium | Pictographic diagrams | Sticky notes |
| Strength | Engaging non-technical stakeholders | Discovering event flows and BC boundaries |
| No conditionals | Yes (separate stories per variant) | Hotspots for unknowns |
| Best for | Many actors, process documentation | Designing event-driven systems |

They complement each other — Domain Storytelling to explore the domain narrative, Event Storming to design the technical event flow.

---

## Impact Mapping and Example Mapping

**Impact Mapping:** A strategic planning technique structured as a 4-level mind map: Goal → Actors → Impacts → Deliverables. Links features to measurable business outcomes. Use before domain modeling to answer *why* you are building something — surfaces which bounded contexts and subdomains matter most.

**Example Mapping:** A short workshop for decomposing user stories before development. Four card types: Story (yellow) → Rules (blue) → Examples (green) → Questions (red). Rules = domain invariants. Examples = BDD scenarios expressing domain behavior.

**Recommended sequence:** Impact Mapping (which stories matter?) → Event Storming / Domain Storytelling (domain discovery) → Example Mapping (story-level design) → BDD scenarios (executable specification).

---

## DDD and Microservices

### Bounded Contexts ≠ Microservices (Vladik Khononov)

A bounded context defines the **largest** service boundary without conflicting models inside it. Strictly following bounded context boundaries produces a well-structured monolith, not microservices. Microservices require further decomposition *within* a bounded context based on operational needs.

**Correct mapping:** 1 bounded context = 1 or more microservices. **Never** span a microservice across multiple bounded contexts — that produces a distributed monolith.

**Non-functional requirements that justify extraction:**
- Dramatically different scalability needs
- Different runtime environments (Python ML model vs. .NET CRUD)
- Team wants independent deployment with zero coordination
- Strict data isolation for compliance (PCI, HIPAA)

### Data Ownership

Each bounded context owns its data. Another service's database must never be accessed directly. Services communicate through APIs or events. Schema changes are internal concerns — only the public API/event schema matters to consumers.

### Anti-Patterns

| Anti-Pattern | Problem |
|---|---|
| Shared database across bounded contexts | Schema coupling, multi-team coordination required |
| Splitting by technical layer | Services for "data access" / "business logic" — no cohesion |
| Distributed monolith | Microservices that must deploy together or fail together |
| Synchronous call chains | Cascading failures, latency multiplication |
| Over-decomposition | Too-fine-grained services → excessive network hops, distributed transactions |
| Data ownership violation | Service reads another service's database directly |

---

## Common DDD Anti-Patterns

### Anemic Domain Model (Martin Fowler)

Domain objects are bags of getters/setters; all logic lives in service classes. Incurs the cost of a domain model without the benefits. Caused by: ORM-generated classes, database-first thinking, using domain services as the default. Context-dependent: for simple CRUD, a transaction script is fine. The anti-pattern only applies when the domain is complex.

### God Aggregate

An aggregate that accumulated every related entity — massive object graphs, lock contention, slow loads. Caused by confusing "things that are related" with "things that must be consistent atomically." Fix: invariant analysis; reference other aggregates by ID only; use eventual consistency between aggregates via domain events.

### Repository as Generic CRUD

A generic `IRepository<T>` with standard CRUD leaks query concerns into callers. Better: domain-meaningful query methods (`FindPendingOrders()`). In CQRS systems, don't use repositories on the read side at all — use dedicated query objects.

### Leaking Infrastructure into the Domain

Domain entities depending on `DbContext`, HTTP clients, loggers, or framework attributes. Destroys testability. Fix: define secondary ports (interfaces) in the domain layer; implement in infrastructure.

### Dogmatic DDD (Applying Everywhere)

Using full tactical DDD in every bounded context. Supporting/generic subdomains should use simpler patterns (CRUD, transaction scripts). Reserve full tactical DDD for core domains with genuine complexity.

### Tactical-Only DDD (Skipping Strategic Work)

Focusing only on aggregates and entities without doing context mapping, bounded contexts, and ubiquitous language work. The real power of DDD is strategic. Context maps are underused but among the most powerful tools for understanding and improving enterprise architecture.

### Not Including Domain Experts

Running domain discovery with technical SMEs instead of actual business experts. The ubiquitous language cannot emerge without the people who actually speak it. The model reflects the developer's mental model instead of the business's.

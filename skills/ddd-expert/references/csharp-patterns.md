# DDD in C# — Modern Implementation Patterns

## Solution Structure

```
Solution.sln
├── src/
│   ├── Domain/                    ← Pure domain model, zero dependencies on infrastructure
│   │   ├── Orders/
│   │   │   ├── Order.cs           ← Aggregate root
│   │   │   ├── OrderLine.cs       ← Child entity
│   │   │   ├── OrderId.cs         ← Strongly typed ID (value object)
│   │   │   ├── OrderStatus.cs     ← Value object / enum
│   │   │   └── Events/
│   │   │       ├── OrderPlaced.cs
│   │   │       └── OrderShipped.cs
│   │   ├── Shared/
│   │   │   ├── AggregateRoot.cs
│   │   │   ├── ValueObject.cs
│   │   │   └── IDomainEvent.cs
│   │   └── Customers/
│   │
│   ├── Application/               ← Use cases, CQRS handlers, interfaces (ports)
│   │   ├── Orders/
│   │   │   ├── Commands/PlaceOrder/
│   │   │   └── Queries/GetOrder/
│   │   ├── Abstractions/
│   │   │   └── IOrderRepository.cs   ← Port (interface defined here, NOT in Infrastructure)
│   │   └── Behaviors/
│   │       ├── LoggingBehavior.cs
│   │       └── ValidationBehavior.cs
│   │
│   ├── Infrastructure/            ← EF Core, repos, external services (adapters)
│   │   ├── Persistence/
│   │   │   ├── AppDbContext.cs
│   │   │   ├── Configurations/
│   │   │   ├── Repositories/
│   │   │   └── Outbox/
│   │   └── Messaging/
│   │
│   └── Presentation/              ← API, minimal API endpoints, DTOs
│
└── tests/
    ├── Domain.UnitTests/          ← Pure domain logic, zero mocks
    ├── Application.IntegrationTests/
    └── Architecture.Tests/        ← NetArchTest / ArchUnitNET rules
```

**Dependency rule:** Domain has zero dependencies. Application depends only on Domain. Infrastructure depends on Application (implements interfaces). Presentation depends on Application.

---

## Value Objects

### Modern Approach: `readonly record struct`

Preferred for primitive-wrapping value objects (stack-allocated, zero heap allocation, structural equality built in):

```csharp
public readonly record struct Money(decimal Amount, string Currency)
    : IComparable<Money>
{
    // Validation in compact constructor
    public Money : this(Amount, Currency)
    {
        if (Amount < 0) throw new ArgumentException("Amount cannot be negative.");
        if (string.IsNullOrWhiteSpace(Currency)) throw new ArgumentException("Currency required.");
    }

    public Money Add(Money other)
    {
        if (Currency != other.Currency) throw new DomainException("Currency mismatch.");
        return this with { Amount = Amount + other.Amount };
    }

    // Records do NOT implement IComparable — add manually if needed for ordering
    public int CompareTo(Money other) => Amount.CompareTo(other.Amount);
    public static bool operator <(Money left, Money right) => left.CompareTo(right) < 0;
    public static bool operator >(Money left, Money right) => left.CompareTo(right) > 0;
    public static bool operator <=(Money left, Money right) => left.CompareTo(right) <= 0;
    public static bool operator >=(Money left, Money right) => left.CompareTo(right) >= 0;
}
```

### Abstract Base Class (for complex value objects)

When you need full control over equality across multiple properties:

```csharp
public abstract class ValueObject : IEquatable<ValueObject>
{
    protected abstract IEnumerable<object> GetEqualityComponents();

    public bool Equals(ValueObject? other)
    {
        if (other is null || other.GetType() != GetType()) return false;
        return GetEqualityComponents().SequenceEqual(other.GetEqualityComponents());
    }

    public override bool Equals(object? obj) => obj is ValueObject vo && Equals(vo);
    public override int GetHashCode() => GetEqualityComponents()
        .Aggregate(0, (hash, c) => HashCode.Combine(hash, c));

    public static bool operator ==(ValueObject? left, ValueObject? right)
        => left?.Equals(right) ?? right is null;
    public static bool operator !=(ValueObject? left, ValueObject? right) => !(left == right);
}

public class Address : ValueObject
{
    public string Street { get; }
    public string City { get; }
    public string Country { get; }

    private Address() { } // Required by EF Core
    public Address(string street, string city, string country)
    {
        Street = Guard.Against.NullOrEmpty(street);
        City = Guard.Against.NullOrEmpty(city);
        Country = Guard.Against.NullOrEmpty(country);
    }

    protected override IEnumerable<object> GetEqualityComponents()
    {
        yield return Street;
        yield return City;
        yield return Country;
    }
}
```

### Strongly Typed IDs

Prevents passing a `CustomerId` where an `OrderId` is expected — caught at compile time:

```csharp
public readonly record struct OrderId(Guid Value)
{
    public static OrderId New() => new(Guid.NewGuid());
    public static OrderId From(Guid value) => new(value);
    public override string ToString() => Value.ToString();

    // Ergonomic operators
    public static implicit operator Guid(OrderId id) => id.Value;
    public static explicit operator OrderId(Guid value) => new(value);
}
```

**EF Core value converter:**
```csharp
builder.Property(o => o.Id)
    .HasConversion(
        id => id.Value,
        value => OrderId.From(value))
    .IsRequired();

// For FK references to other aggregates:
builder.Property(o => o.CustomerId)
    .HasConversion(
        id => id.Value,
        value => new CustomerId(value));
```

**Source generator option:** The `andrewlock/StronglyTypedId` NuGet package auto-generates converters, JSON serializers, and TypeConverters from a `[StronglyTypedId]` attribute.

---

## Aggregate Root

```csharp
public abstract class AggregateRoot
{
    private readonly List<IDomainEvent> _domainEvents = new();

    public IReadOnlyCollection<IDomainEvent> DomainEvents => _domainEvents.AsReadOnly();

    protected void RaiseDomainEvent(IDomainEvent domainEvent)
        => _domainEvents.Add(domainEvent);

    public void ClearDomainEvents() => _domainEvents.Clear();
}

public class Order : AggregateRoot
{
    private readonly List<OrderLine> _lines = new();

    public OrderId Id { get; private set; }
    public CustomerId CustomerId { get; private set; }
    public OrderStatus Status { get; private set; }
    public IReadOnlyCollection<OrderLine> Lines => _lines.AsReadOnly();

    // EF Core parameterless constructor (private to enforce factory usage)
    private Order() { }

    // Factory method — validates invariants on creation
    public static Order Place(CustomerId customerId, IEnumerable<OrderLineData> lines)
    {
        var lineList = lines.ToList();
        if (!lineList.Any())
            throw new DomainException("An order must have at least one line.");

        var order = new Order
        {
            Id = OrderId.New(),
            CustomerId = customerId,
            Status = OrderStatus.Pending
        };

        foreach (var line in lineList)
            order._lines.Add(new OrderLine(line.ProductId, line.Quantity, line.UnitPrice));

        order.RaiseDomainEvent(new OrderPlaced(order.Id, order.CustomerId));
        return order;
    }

    public void Confirm()
    {
        if (Status != OrderStatus.Pending)
            throw new DomainException("Only pending orders can be confirmed.");

        Status = OrderStatus.Confirmed;
        RaiseDomainEvent(new OrderConfirmed(Id));
    }

    public void Ship(TrackingNumber trackingNumber)
    {
        if (Status != OrderStatus.Confirmed)
            throw new DomainException("Only confirmed orders can be shipped.");

        Status = OrderStatus.Shipped;
        RaiseDomainEvent(new OrderShipped(Id, trackingNumber));
    }
}
```

---

## Domain Events

```csharp
// Marker interface — implements MediatR INotification for in-process dispatch
public interface IDomainEvent : INotification
{
    Guid EventId { get; }
    DateTimeOffset OccurredOn { get; }
}

// Concrete event (immutable record)
public record OrderPlaced(
    OrderId OrderId,
    CustomerId CustomerId,
    Guid EventId,
    DateTimeOffset OccurredOn) : IDomainEvent
{
    public OrderPlaced(OrderId orderId, CustomerId customerId)
        : this(orderId, customerId, Guid.NewGuid(), DateTimeOffset.UtcNow) { }
}
```

### Dispatch Pattern 1: SaveChanges Override (Simple)

```csharp
public class AppDbContext : DbContext
{
    private readonly IMediator _mediator;

    public override async Task<int> SaveChangesAsync(CancellationToken ct = default)
    {
        var aggregates = ChangeTracker.Entries<AggregateRoot>()
            .Where(e => e.Entity.DomainEvents.Any())
            .Select(e => e.Entity)
            .ToList();

        var events = aggregates.SelectMany(a => a.DomainEvents).ToList();

        var result = await base.SaveChangesAsync(ct);

        // Dispatch AFTER commit (post-commit = side effects don't roll back with main tx)
        aggregates.ForEach(a => a.ClearDomainEvents());
        foreach (var evt in events)
            await _mediator.Publish(evt, ct);

        return result;
    }
}
```

### Dispatch Pattern 2: EF Core Interceptor (Production)

```csharp
public class DomainEventDispatcherInterceptor : SaveChangesInterceptor
{
    private readonly IMediator _mediator;

    public DomainEventDispatcherInterceptor(IMediator mediator) => _mediator = mediator;

    public override async ValueTask<int> SavedChangesAsync(
        SaveChangesCompletedEventData eventData,
        int result,
        CancellationToken ct = default)
    {
        await DispatchAsync(eventData.Context!, ct);
        return result;
    }

    private async Task DispatchAsync(DbContext context, CancellationToken ct)
    {
        var aggregates = context.ChangeTracker.Entries<AggregateRoot>()
            .Where(e => e.Entity.DomainEvents.Any())
            .Select(e => e.Entity)
            .ToList();

        var events = aggregates.SelectMany(a => a.DomainEvents).ToList();
        aggregates.ForEach(a => a.ClearDomainEvents());

        foreach (var evt in events)
            await _mediator.Publish(evt, ct);
    }
}
```

### Dispatch Pattern 3: Transactional Outbox (Reliable)

Solves the dual-write problem — events are persisted in the same transaction as the aggregate, then a background job publishes them:

```csharp
// Step 1: EF Core interceptor serializes events to outbox table (same transaction)
public class OutboxInterceptor : SaveChangesInterceptor
{
    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
        DbContextEventData eventData, InterceptionResult<int> result, CancellationToken ct = default)
    {
        var context = eventData.Context!;
        var outboxMessages = context.ChangeTracker.Entries<AggregateRoot>()
            .SelectMany(e => e.Entity.DomainEvents)
            .Select(evt => new OutboxMessage
            {
                Id = Guid.NewGuid(),
                Type = evt.GetType().FullName!,
                Content = JsonSerializer.Serialize(evt, evt.GetType()),
                OccurredOn = DateTime.UtcNow
            })
            .ToList();

        // Clear BEFORE SaveChanges to avoid double-dispatch
        context.ChangeTracker.Entries<AggregateRoot>()
            .ToList()
            .ForEach(e => e.Entity.ClearDomainEvents());

        context.Set<OutboxMessage>().AddRange(outboxMessages);
        return base.SavingChangesAsync(eventData, result, ct);
    }
}

// Step 2: Background job (Quartz.NET / Hangfire) reads outbox and publishes
public class ProcessOutboxJob : IJob
{
    public async Task Execute(IJobExecutionContext context)
    {
        var messages = await _db.OutboxMessages
            .Where(m => m.ProcessedOn == null)
            .OrderBy(m => m.OccurredOn)
            .Take(20)
            .ToListAsync();

        foreach (var message in messages)
        {
            var eventType = Type.GetType(message.Type)!;
            var evt = (IDomainEvent)JsonSerializer.Deserialize(message.Content, eventType)!;
            await _mediator.Publish(evt);
            message.ProcessedOn = DateTime.UtcNow;
        }

        await _db.SaveChangesAsync();
    }
}
```

**Tradeoff:** At-least-once delivery → consumers must be idempotent. **Libraries:** MassTransit has built-in transactional outbox with EF Core.

---

## EF Core Aggregate Configuration

### IEntityTypeConfiguration

```csharp
public class OrderConfiguration : IEntityTypeConfiguration<Order>
{
    public void Configure(EntityTypeBuilder<Order> builder)
    {
        builder.ToTable("Orders");
        builder.HasKey(o => o.Id);

        builder.Property(o => o.Id)
            .HasConversion(id => id.Value, v => OrderId.From(v));
        builder.Property(o => o.CustomerId)
            .HasConversion(id => id.Value, v => new CustomerId(v));

        // Value object as owned entity (EF Core 2+)
        builder.OwnsOne(o => o.ShippingAddress, addr =>
        {
            addr.Property(a => a.Street).HasColumnName("ShippingStreet");
            addr.Property(a => a.City).HasColumnName("ShippingCity");
            addr.Property(a => a.Country).HasColumnName("ShippingCountry");
        });

        // EF Core 8+: ComplexProperty (more DDD-native, no hidden key)
        // builder.ComplexProperty(o => o.ShippingAddress, addr => {
        //     addr.Property(a => a.Street).HasColumnName("ShippingStreet");
        // });

        // Private collection via backing field
        builder.HasMany(o => o.Lines)
            .WithOne()
            .HasForeignKey("OrderId")
            .IsRequired()
            .OnDelete(DeleteBehavior.Cascade);

        builder.Navigation(o => o.Lines)
            .UsePropertyAccessMode(PropertyAccessMode.Field);

        // Optimistic concurrency
        builder.Property<byte[]>("RowVersion").IsRowVersion();
    }
}
```

### EF Core 8 ComplexProperty vs. Owned Entity

| | OwnsOne / OwnsMany (pre-EF8) | ComplexProperty (EF8+) |
|---|---|---|
| Identity | Has hidden key | No key — true value object |
| Null support | Yes | No (EF8 limitation) |
| Collection support | OwnsMany works | No collection support yet |
| JSON column support | Yes | No (EF8 limitation) |
| DDD alignment | Good | Better (no identity) |

Use `ComplexProperty` for single value objects in EF8+. Use `OwnsMany` for value object collections.

### Loading Aggregates

Always load the complete aggregate — partial loading breaks invariants:

```csharp
public async Task<Order?> GetByIdAsync(OrderId id, CancellationToken ct)
{
    return await _context.Orders
        .Include(o => o.Lines)
        .ThenInclude(l => l.Discounts)
        .AsSplitQuery() // avoids cartesian explosion for multiple collections
        .FirstOrDefaultAsync(o => o.Id == id, ct);
}
```

---

## Repository

```csharp
// Domain layer — interface only (secondary port in hexagonal architecture)
public interface IOrderRepository
{
    Task<Order?> GetByIdAsync(OrderId id, CancellationToken ct = default);
    Task AddAsync(Order order, CancellationToken ct = default);
    // Domain-meaningful queries, not generic Find(predicate)
    Task<IReadOnlyList<Order>> GetPendingOrdersAsync(CancellationToken ct = default);
}

// Infrastructure layer — EF Core implementation (adapter)
public class OrderRepository : IOrderRepository
{
    private readonly AppDbContext _context;

    public OrderRepository(AppDbContext context) => _context = context;

    public Task<Order?> GetByIdAsync(OrderId id, CancellationToken ct)
        => _context.Orders
            .Include(o => o.Lines)
            .FirstOrDefaultAsync(o => o.Id == id, ct);

    public Task AddAsync(Order order, CancellationToken ct)
    {
        _context.Orders.Add(order);
        return Task.CompletedTask; // SaveChanges called by Unit of Work (DbContext)
    }
}
```

---

## Application Service (Command Handler with MediatR)

```csharp
public record PlaceOrderCommand(
    Guid CustomerId,
    List<OrderLineInput> Lines) : IRequest<OrderId>;

public class PlaceOrderCommandHandler : IRequestHandler<PlaceOrderCommand, OrderId>
{
    private readonly IOrderRepository _orders;

    public PlaceOrderCommandHandler(IOrderRepository orders) => _orders = orders;

    public async Task<OrderId> Handle(PlaceOrderCommand cmd, CancellationToken ct)
    {
        // Application service: thin orchestration, no business decisions
        var lines = cmd.Lines
            .Select(l => new OrderLineData(
                ProductId.From(l.ProductId),
                l.Quantity,
                new Money(l.UnitPrice, l.Currency)))
            .ToList();

        var order = Order.Place(CustomerId.From(cmd.CustomerId), lines);

        await _orders.AddAsync(order, ct);
        // Domain events dispatched automatically on SaveChanges via interceptor

        return order.Id;
    }
}
```

---

## CQRS with MediatR

### Command Side — Uses Domain Model

(See command handler above)

### Query Side — Bypasses Domain Model

```csharp
// Query: no business logic, returns DTOs directly
public record GetOrderQuery(Guid OrderId) : IRequest<OrderDto?>;

// Option A: Dapper (preferred for complex queries)
public class GetOrderQueryHandler : IRequestHandler<GetOrderQuery, OrderDto?>
{
    private readonly IDbConnection _db;

    public async Task<OrderDto?> Handle(GetOrderQuery query, CancellationToken ct)
    {
        const string sql = """
            SELECT o.Id, o.Status, ol.ProductId, ol.Quantity, ol.UnitPrice
            FROM Orders o
            JOIN OrderLines ol ON ol.OrderId = o.Id
            WHERE o.Id = @OrderId
            """;

        var results = await _db.QueryAsync<OrderDto>(sql, new { query.OrderId });
        return results.FirstOrDefault();
    }
}

// Option B: EF Core projections (for simpler cases)
public async Task<OrderDto?> Handle(GetOrderQuery query, CancellationToken ct)
{
    return await _context.Orders
        .AsNoTracking()
        .Where(o => o.Id == OrderId.From(query.OrderId))
        .Select(o => new OrderDto(o.Id.Value, o.Status.ToString(), o.Lines.Count))
        .FirstOrDefaultAsync(ct);
}
```

**Rule:** EF Core for writes (domain model), Dapper for complex reads (flat DTOs). EF Core `AsNoTracking().Select()` is fine for simple query cases.

### MediatR Pipeline Behaviors

```csharp
// Registration order matters — first registered = outermost wrapper
services.AddTransient(typeof(IPipelineBehavior<,>), typeof(LoggingBehavior<,>));
services.AddTransient(typeof(IPipelineBehavior<,>), typeof(ValidationBehavior<,>));
services.AddTransient(typeof(IPipelineBehavior<,>), typeof(TransactionBehavior<,>));

// Logging behavior (wraps all requests)
public class LoggingBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : notnull
{
    public async Task<TResponse> Handle(
        TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        _logger.LogInformation("Handling {Request}", typeof(TRequest).Name);
        var response = await next();
        _logger.LogInformation("Handled {Request}", typeof(TRequest).Name);
        return response;
    }
}

// Validation behavior (FluentValidation)
public class ValidationBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : notnull
{
    private readonly IEnumerable<IValidator<TRequest>> _validators;

    public async Task<TResponse> Handle(
        TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        if (!_validators.Any()) return await next();

        var failures = _validators
            .Select(v => v.Validate(new ValidationContext<TRequest>(request)))
            .SelectMany(r => r.Errors)
            .Where(f => f != null)
            .ToList();

        if (failures.Any()) throw new ValidationException(failures);

        return await next();
    }
}

// Transaction behavior (only for commands, not queries)
public class TransactionBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : ICommand // marker interface to skip queries
{
    public async Task<TResponse> Handle(
        TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        await using var tx = await _context.Database.BeginTransactionAsync(ct);
        try
        {
            var response = await next();
            await tx.CommitAsync(ct);
            return response;
        }
        catch
        {
            await tx.RollbackAsync(ct);
            throw;
        }
    }
}
```

---

## Domain Service Example

```csharp
public class TransferFundsService
{
    private readonly IAccountRepository _accounts;

    public TransferFundsService(IAccountRepository accounts) => _accounts = accounts;

    public async Task TransferAsync(AccountId from, AccountId to, Money amount, CancellationToken ct)
    {
        var source = await _accounts.GetByIdAsync(from, ct)
            ?? throw new NotFoundException($"Account {from} not found.");
        var target = await _accounts.GetByIdAsync(to, ct)
            ?? throw new NotFoundException($"Account {to} not found.");

        source.Debit(amount);   // invariants enforced inside aggregate
        target.Credit(amount);

        await _accounts.UpdateAsync(source, ct);
        await _accounts.UpdateAsync(target, ct);
    }
}
```

---

## Testing DDD in C#

### Unit Testing Aggregates (No Mocks)

Aggregates are pure domain objects — test them with zero mocking:

```csharp
public class OrderTests
{
    [Fact]
    public void Place_WithValidLines_RaisesOrderPlacedEvent()
    {
        var customerId = new CustomerId(Guid.NewGuid());
        var lines = new[] { new OrderLineData(new ProductId(1), 2, new Money(50m, "USD")) };

        var order = Order.Place(customerId, lines);

        var evt = order.DomainEvents.Should().ContainSingle()
            .Which.Should().BeOfType<OrderPlaced>().Subject;
        evt.CustomerId.Should().Be(customerId);
    }

    // Given-When-Then style
    [Fact]
    public void Given_ConfirmedOrder_When_Shipped_Then_StatusIsShipped_And_EventRaised()
    {
        // Given
        var order = Order.Place(new CustomerId(Guid.NewGuid()), ValidLines());
        order.Confirm();
        order.ClearDomainEvents();

        // When
        order.Ship(new TrackingNumber("TRACK-123"));

        // Then
        order.Status.Should().Be(OrderStatus.Shipped);
        order.DomainEvents.Should().ContainSingle()
            .Which.Should().BeOfType<OrderShipped>();
    }

    [Fact]
    public void Ship_PendingOrder_ThrowsDomainException()
    {
        var order = Order.Place(new CustomerId(Guid.NewGuid()), ValidLines());

        var act = () => order.Ship(new TrackingNumber("TRACK-123"));

        act.Should().Throw<DomainException>();
    }
}
```

### Integration Testing Repositories

Use SQLite in-memory (or Testcontainers) — **never** the EF in-memory provider (it doesn't enforce constraints or transactions):

```csharp
public class OrderRepositoryTests : IClassFixture<DatabaseFixture>
{
    [Fact]
    public async Task GetByIdAsync_ExistingOrder_ReturnsFullAggregate()
    {
        var order = Order.Place(new CustomerId(Guid.NewGuid()), ValidLines());
        await _repository.AddAsync(order, default);
        await _context.SaveChangesAsync();

        // Reset EF change tracker to force a real DB read
        _context.ChangeTracker.Clear();

        var loaded = await _repository.GetByIdAsync(order.Id, default);

        loaded.Should().NotBeNull();
        loaded!.Lines.Should().HaveCount(1);
    }
}

public class DatabaseFixture : IDisposable
{
    private readonly SqliteConnection _connection;

    public DatabaseFixture()
    {
        _connection = new SqliteConnection("Data Source=:memory:");
        _connection.Open();
        CreateContext().Database.EnsureCreated();
    }

    public AppDbContext CreateContext() => new(
        new DbContextOptionsBuilder<AppDbContext>().UseSqlite(_connection).Options);

    public void Dispose() => _connection.Dispose();
}
```

### Architecture Tests

```csharp
[Fact]
public void Domain_Should_Not_Depend_On_Infrastructure()
{
    var result = Types.InAssembly(DomainAssembly)
        .ShouldNot()
        .HaveDependencyOn(InfrastructureNamespace)
        .GetResult();

    result.IsSuccessful.Should().BeTrue();
}
```

---

## Common Mistakes in C# DDD

| Mistake | Fix |
|---|---|
| Anemic domain model (logic in services, not aggregates) | Move behavior into aggregates; prefer `order.Confirm()` over `orderService.Confirm(order)` |
| Domain model referencing EF Core / infrastructure | Keep Domain project with zero infrastructure dependencies |
| One huge "God" aggregate | Use invariant analysis to find the right boundary; small aggregates |
| Generic `IRepository<T>` with CRUD | Domain-meaningful query methods; use Dapper for reads in CQRS |
| Public setters on aggregate properties | Use `private set` or `init`; enforce changes through methods |
| Raising domain events from application services | Aggregates raise events; application services only dispatch/save |
| Using `new Guid()` directly for entity IDs | Typed IDs with factory methods (`OrderId.New()`) |
| `IQueryable` leaking out of repositories | Defined, meaningful repository methods only |
| Using EF in-memory provider for tests | SQLite in-memory or Testcontainers |
| Business logic in command handlers | Command handler = thin orchestration; business logic in aggregate |

---

## Reference Repositories

| Repo | What It Shows |
|---|---|
| [kgrzybek/modular-monolith-with-ddd](https://github.com/kgrzybek/modular-monolith-with-ddd) | Full DDD, modular architecture, EF Core, domain events, outbox |
| [ardalis/CleanArchitecture](https://github.com/ardalis/CleanArchitecture) | Clean Architecture template for .NET |
| [amantinband/clean-architecture](https://github.com/amantinband/clean-architecture) | Comprehensive test coverage example |
| [andrewlock/StronglyTypedId](https://github.com/andrewlock/StronglyTypedId) | Source generator for strongly typed IDs |

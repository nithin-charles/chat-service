# Architecture Patterns Reference

## Clean Architecture

### Project Structure
```
src/
├── Domain/              # No external dependencies
│   ├── Entities/
│   ├── ValueObjects/
│   ├── Events/
│   └── Exceptions/
├── Application/         # Depends only on Domain
│   ├── Commands/
│   ├── Queries/
│   ├── Interfaces/
│   └── Behaviors/
├── Infrastructure/      # Depends on Application
│   ├── Persistence/
│   ├── Messaging/
│   └── ExternalServices/
└── Api/                 # Depends on Application & Infrastructure
    ├── Controllers/
    ├── Middleware/
    └── Configuration/
```

### Domain Layer
```csharp
public class Order : Entity, IAggregateRoot
{
    private readonly List<OrderItem> _items = new();
    
    public Guid CustomerId { get; private set; }
    public IReadOnlyCollection<OrderItem> Items => _items.AsReadOnly();
    public OrderStatus Status { get; private set; }
    
    private Order() { } // EF Core protected/private constructor
    
    public static Order Create(Guid customerId)
    {
        return new Order
        {
            Id = Guid.NewGuid(),
            CustomerId = customerId,
            Status = OrderStatus.Pending
        };
    }
    
    public void AddItem(Product product, int quantity)
    {
        if (Status != OrderStatus.Pending)
            throw new DomainException("Cannot modify submitted order");
            
        _items.Add(new OrderItem(product.Id, product.Price, quantity));
    }
    
    public void Submit()
    {
        if (!_items.Any())
            throw new DomainException("Cannot submit empty order");
            
        Status = OrderStatus.Submitted;
        AddDomainEvent(new OrderSubmittedEvent(Id));
    }
}
```

### CQRS with MediatR

```csharp
// Command
public record CreateOrderCommand(Guid CustomerId, List<OrderItemDto> Items) : IRequest<Guid>;

public class CreateOrderHandler : IRequestHandler<CreateOrderCommand, Guid>
{
    private readonly IOrderRepository _repository;
    private readonly IUnitOfWork _unitOfWork;
    
    public async Task<Guid> Handle(CreateOrderCommand request, CancellationToken ct)
    {
        var order = Order.Create(request.CustomerId);
        foreach (var item in request.Items)
        {
            order.AddItem(item.ProductId, item.Quantity);
        }
        
        await _repository.AddAsync(order, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        
        return order.Id;
    }
}

// Query
public record GetOrderByIdQuery(Guid Id) : IRequest<OrderDto?>;

public class GetOrderByIdHandler : IRequestHandler<GetOrderByIdQuery, OrderDto?>
{
    private readonly IReadOnlyDbContext _context;
    
    public async Task<OrderDto?> Handle(GetOrderByIdQuery request, CancellationToken ct)
    {
        return await _context.Orders
            .AsNoTracking()
            .Where(o => o.Id == request.Id)
            .Select(o => new OrderDto
            {
                Id = o.Id,
                Status = o.Status,
                Items = o.Items.Select(i => new OrderItemDto { ... }).ToList()
            })
            .FirstOrDefaultAsync(ct);
    }
}
```

### Pipeline Behaviors (Cross-Cutting Concerns)

```csharp
public class ValidationBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : IRequest<TResponse>
{
    private readonly IEnumerable<IValidator<TRequest>> _validators;
    
    public async Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        if (!_validators.Any()) return await next();
        
        var context = new ValidationContext<TRequest>(request);
        var validationResults = await Task.WhenAll(_validators.Select(v => v.ValidateAsync(context, ct)));
        var failures = validationResults.SelectMany(r => r.Errors).Where(f => f != null).ToList();
        
        if (failures.Any())
            throw new ValidationException(failures);
            
        return await next();
    }
}

public class LoggingBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
{
    public async Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        var requestName = typeof(TRequest).Name;
        Log.Information("Handling {RequestName}", requestName);
        var response = await next();
        Log.Information("Handled {RequestName}", requestName);
        return response;
    }
}
```

### Result Pattern

```csharp
public record Result
{
    public bool IsSuccess { get; }
    public bool IsFailure => !IsSuccess;
    public Error Error { get; }
    
    private Result(bool isSuccess, Error error)
    {
        IsSuccess = isSuccess;
        Error = error;
    }
    
    public static Result Success() => new(true, Error.None);
    public static Result Failure(Error error) => new(false, error);
    public static Result<T> Success<T>(T value) => new(true, Error.None, value);
    public static Result<T> Failure<T>(Error error) => new(false, error, default!);
}

public record Result<T> : Result
{
    public T Value { get; }
    
    internal Result(bool isSuccess, Error error, T value) : base(isSuccess, error)
    {
        Value = value;
    }
}

public record Error(string Code, string Message)
{
    public static readonly Error None = new(string.Empty, string.Empty);
    public static readonly Error NotFound = new("Error.NotFound", "The requested resource was not found.");
    public static readonly Error Validation = new("Error.Validation", "A validation error occurred.");
}
```

## Vertical Slice Architecture

```csharp
// Feature-based organization: Features/Orders/CreateOrder/
public class CreateOrder : IFeature
{
    public record Command(Guid CustomerId, List<Item> Items) : IRequest<Guid>;
    public record Item(Guid ProductId, int Quantity);
    
    public class Handler : IRequestHandler<Command, Guid>
    {
        // Handler implementation
    }
    
    public class Validator : AbstractValidator<Command>
    {
        // Validation rules
    }
    
    public class Endpoint : IEndpoint
    {
        public void Map(IEndpointRouteBuilder app)
        {
            app.MapPost("/api/orders", async (Command command, ISender sender) =>
            {
                var id = await sender.Send(command);
                return Results.Created($"/api/orders/{id}", id);
            });
        }
    }
}
```

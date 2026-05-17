# Microservices Patterns Reference

## Service Communication

### HTTP Client with Resilience
```csharp
builder.Services.AddHttpClient<IOrderServiceClient, OrderServiceClient>(client =>
{
    client.BaseAddress = new Uri("https://orders.api");
    client.Timeout = TimeSpan.FromSeconds(30);
})
.AddStandardResilienceHandler(options =>
{
    options.Retry.MaxRetryAttempts = 3;
    options.CircuitBreaker.SamplingDuration = TimeSpan.FromSeconds(30);
    options.TotalRequestTimeout.Timeout = TimeSpan.FromSeconds(60);
});
```

### gRPC
```csharp
// Service definition
builder.Services.AddGrpc();
app.MapGrpcService<OrderServiceImpl>();

// Client
builder.Services.AddGrpcClient<OrderService.OrderServiceClient>(o =>
{
    o.Address = new Uri("https://orders.api");
});
```

### Message Bus (RabbitMQ/Azure Service Bus)
```csharp
builder.Services.AddMassTransit(x =>
{
    x.UsingRabbitMq((context, cfg) =>
    {
        cfg.Host("rabbitmq://localhost");
        cfg.ReceiveEndpoint("order-created", e =>
        {
            e.ConfigureConsumer<OrderCreatedConsumer>(context);
        });
    });
});
```

## Service Discovery

```csharp
builder.Services.AddServiceDiscovery();
builder.Services.AddHttpClient<CatalogServiceClient>()
    .UseServiceDiscovery(ServiceDiscoveryStrategy.RoundRobin);
```

## Distributed Tracing

```csharp
builder.Services.AddOpenTelemetry()
    .WithTracing(tracing =>
    {
        tracing.AddAspNetCoreInstrumentation()
               .AddHttpClientInstrumentation()
               .AddSource("MassTransit")
               .AddJaegerExporter();
    })
    .WithMetrics(metrics =>
    {
        metrics.AddAspNetCoreInstrumentation()
               .AddPrometheusExporter();
    });
```

## Saga Pattern

```csharp
public class OrderSaga : MassTransitStateMachine<OrderState>
{
    public State InventoryReserved { get; private set; }
    public State PaymentProcessed { get; private set; }
    
    public Event<OrderSubmitted> OrderSubmitted { get; private set; }
    public Event<InventoryReserved> InventoryReservedEvent { get; private set; }
    
    public OrderSaga()
    {
        Initially(
            When(OrderSubmitted)
                .Then(context => context.Instance.OrderId = context.Data.OrderId)
                .TransitionTo(InventoryReserved));
                
        During(InventoryReserved,
            When(InventoryReservedEvent)
                .Then(context => context.Instance.InventoryReserved = true)
                .Finalize());
    }
}
```

## API Gateway (YARP)

```csharp
builder.Services.AddReverseProxy()
    .LoadFromConfig(builder.Configuration.GetSection("ReverseProxy"));

app.MapReverseProxy();
```

```json
{
  "ReverseProxy": {
    "Routes": {
      "orders": {
        "ClusterId": "orders",
        "Match": { "Path": "/api/orders/{**catch-all}" }
      }
    },
    "Clusters": {
      "orders": {
        "Destinations": {
          "orders-api": { "Address": "https://orders-service:8080" }
        }
      }
    }
  }
}
```

## Container Configuration

```csharp
builder.WebHost.UseKestrel(options =>
{
    options.ListenAnyIP(8080);
    options.ListenAnyIP(8443, listenOptions => listenOptions.UseHttps());
});

// Graceful shutdown
app.Lifetime.ApplicationStopping.Register(() =>
{
    // Drain connections
});
```

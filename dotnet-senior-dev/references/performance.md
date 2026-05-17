# Performance Optimization Reference

## Async/Await Best Practices

```csharp
// DO: Return Task directly when no continuation needed
public Task<User?> GetByIdAsync(Guid id) => _context.Users.FindAsync(id).AsTask();

// DON'T: Unnecessary await adds state machine overhead
public async Task<User?> GetByIdAsync(Guid id) => await _context.Users.FindAsync(id);

// DO: Use ConfigureAwait(false) in libraries
public async Task ProcessAsync()
{
    await _repository.SaveAsync().ConfigureAwait(false);
}

// DO: Use ValueTask for hot paths that often complete synchronously
public ValueTask<int> GetCountAsync()
{
    if (_cachedCount.HasValue)
        return new ValueTask<int>(_cachedCount.Value);
    return new ValueTask<int>(FetchCountAsync());
}
```

## Memory Management

```csharp
// Use ArrayPool<T> for temporary buffers
public void ProcessData(byte[] data)
{
    byte[] buffer = ArrayPool<byte>.Shared.Rent(4096);
    try
    {
        // Use buffer
    }
    finally
    {
        ArrayPool<byte>.Shared.Return(buffer);
    }
}

// Use Span<T> and Memory<T> for slicing without allocation
public int ParseHeader(ReadOnlySpan<byte> header)
{
    var id = header.Slice(0, 4);
    var length = header.Slice(4, 4);
    return BitConverter.ToInt32(length);
}

// Use string.Create for complex string building
public string FormatName(string first, string last) =>
    string.Create(null, stackalloc char[128], $"{first} {last}");
```

## Caching

```csharp
// HybridCache (.NET 9+) - combines L1 (memory) and L2 (distributed)
builder.Services.AddHybridCache();

public class ProductService
{
    private readonly IHybridCache _cache;
    
    public async Task<Product?> GetAsync(Guid id)
    {
        return await _cache.GetOrCreateAsync(
            $"product:{id}",
            async cancel => await _dbContext.Products.FindAsync(id, cancel),
            new HybridCacheEntryOptions
            {
                LocalCacheExpiration = TimeSpan.FromMinutes(5),
                Expiration = TimeSpan.FromHours(1)
            });
    }
}

// IMemoryCache for simple cases
builder.Services.AddMemoryCache();
```

## Object Pooling

```csharp
builder.Services.AddSingleton<ObjectPoolProvider, DefaultObjectPoolProvider>();
builder.Services.AddSingleton(serviceProvider =>
{
    var provider = serviceProvider.GetRequiredService<ObjectPoolProvider>();
    return provider.Create(new StringBuilderPooledObjectPolicy
    {
        InitialCapacity = 1024,
        MaximumRetainedCapacity = 4096
    });
});
```

## Response Compression

```csharp
builder.Services.AddResponseCompression(options =>
{
    options.EnableForHttps = true;
    options.Providers.Add<BrotliCompressionProvider>();
    options.Providers.Add<GzipCompressionProvider>();
});

app.UseResponseCompression();
```

## Database Performance

```csharp
// Use split queries for complex includes
var orders = await context.Orders
    .Include(o => o.Items)
    .Include(o => o.Customer)
    .AsSplitQuery()
    .ToListAsync();

// Use raw SQL for complex reports
var results = await context.Database
    .SqlQueryRaw<OrderSummary>(@"
        SELECT o.Id, COUNT(oi.Id) as ItemCount
        FROM Orders o
        JOIN OrderItems oi ON o.Id = oi.OrderId
        GROUP BY o.Id")
    .ToListAsync();

// Connection resiliency
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(connectionString, sqlOptions =>
    {
        sqlOptions.EnableRetryOnFailure(
            maxRetryCount: 3,
            maxRetryDelay: TimeSpan.FromSeconds(30),
            errorNumbersToAdd: null);
    }));
```

## Benchmarking

```csharp
[MemoryDiagnoser]
public class StringConcatBenchmarks
{
    [Benchmark(Baseline = true)]
    public string StringConcat() => string.Concat("Hello", " ", "World");
    
    [Benchmark]
    public string Interpolation() => $"Hello {"World"}";
    
    [Benchmark]
    public string StringBuilder()
    {
        var sb = new StringBuilder();
        sb.Append("Hello");
        sb.Append(" ");
        sb.Append("World");
        return sb.ToString();
    }
}
```

## NativeAOT Considerations

```csharp
// Publish with NativeAOT for faster startup and smaller size
// Add to .csproj:
// <PublishAot>true</PublishAot>

// Use source generators instead of reflection
[JsonSerializable(typeof(UserDto))]
public partial class AppJsonContext : JsonSerializerContext { }

// Use ConfigurationBinder source generator
// <EnableConfigurationBindingGenerator>true</EnableConfigurationBindingGenerator>
```

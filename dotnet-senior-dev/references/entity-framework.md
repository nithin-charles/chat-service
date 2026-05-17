# Entity Framework Core Reference

## DbContext Setup

```csharp
public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }
    
    public DbSet<User> Users => Set<User>();
    public DbSet<Order> Orders => Set<Order>();
    
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
        
        // Global query filter (soft delete)
        modelBuilder.Entity<User>().HasQueryFilter(u => !u.IsDeleted);
    }
}
```

## Entity Configuration (Fluent API)

```csharp
public class UserConfiguration : IEntityTypeConfiguration<User>
{
    public void Configure(EntityTypeBuilder<User> builder)
    {
        builder.ToTable("users", "app");
        builder.HasKey(u => u.Id);
        builder.HasIndex(u => u.Email).IsUnique();
        
        builder.Property(u => u.Email)
               .HasMaxLength(256)
               .IsRequired();
               
        builder.Property(u => u.CreatedAt)
               .HasDefaultValueSql("CURRENT_TIMESTAMP");
               
        builder.HasMany(u => u.Orders)
               .WithOne(o => o.User)
               .HasForeignKey(o => o.UserId)
               .OnDelete(DeleteBehavior.Cascade);
    }
}
```

## Repository Pattern

```csharp
public interface IRepository<T> where T : class
{
    Task<T?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<IReadOnlyList<T>> ListAsync(Expression<Func<T, bool>> predicate, CancellationToken ct = default);
    Task<T> AddAsync(T entity, CancellationToken ct = default);
    Task UpdateAsync(T entity, CancellationToken ct = default);
    Task DeleteAsync(T entity, CancellationToken ct = default);
}

public class EfRepository<T> : IRepository<T> where T : class
{
    protected readonly AppDbContext _context;
    
    public EfRepository(AppDbContext context) => _context = context;
    
    public virtual async Task<T?> GetByIdAsync(Guid id, CancellationToken ct = default)
        => await _context.Set<T>().FindAsync(new object[] { id }, ct);
        
    public virtual async Task<IReadOnlyList<T>> ListAsync(Expression<Func<T, bool>> predicate, CancellationToken ct = default)
        => await _context.Set<T>().Where(predicate).ToListAsync(ct);
        
    public virtual async Task<T> AddAsync(T entity, CancellationToken ct = default)
    {
        _context.Set<T>().Add(entity);
        await _context.SaveChangesAsync(ct);
        return entity;
    }
    
    public virtual Task UpdateAsync(T entity, CancellationToken ct = default)
    {
        _context.Entry(entity).State = EntityState.Modified;
        return _context.SaveChangesAsync(ct);
    }
    
    public virtual Task DeleteAsync(T entity, CancellationToken ct = default)
    {
        _context.Set<T>().Remove(entity);
        return _context.SaveChangesAsync(ct);
    }
}
```

## Unit of Work

```csharp
public interface IUnitOfWork
{
    Task<int> SaveChangesAsync(CancellationToken ct = default);
    Task<IDbContextTransaction> BeginTransactionAsync(CancellationToken ct = default);
}

public class EfUnitOfWork : IUnitOfWork
{
    private readonly AppDbContext _context;
    
    public EfUnitOfWork(AppDbContext context) => _context = context;
    
    public Task<int> SaveChangesAsync(CancellationToken ct = default) => _context.SaveChangesAsync(ct);
    public Task<IDbContextTransaction> BeginTransactionAsync(CancellationToken ct = default) => _context.Database.BeginTransactionAsync(ct);
}
```

## Migrations Best Practices

```bash
# Add migration with descriptive name
dotnet ef migrations add AddUserProfileTable --project src/Infrastructure --startup-project src/Api

# Apply migrations
dotnet ef database update --project src/Infrastructure --startup-project src/Api

# Generate SQL script for production
dotnet ef migrations script --project src/Infrastructure --startup-project src/Api --output deploy.sql

# Remove last migration (only if not applied)
dotnet ef migrations remove --project src/Infrastructure --startup-project src/Api
```

## Performance Optimization

```csharp
// Use AsNoTracking for read-only queries
var users = await context.Users.AsNoTracking().ToListAsync();

// Use Include for eager loading (avoid N+1)
var usersWithOrders = await context.Users
    .Include(u => u.Orders)
    .ThenInclude(o => o.Items)
    .ToListAsync();

// Use projection to select only needed fields
var dtos = await context.Users
    .Select(u => new UserDto { Id = u.Id, Email = u.Email })
    .ToListAsync();

// Use ExecuteUpdate for bulk updates
await context.Users
    .Where(u => u.LastLogin < DateTime.UtcNow.AddYears(-1))
    .ExecuteUpdateAsync(setters => setters.SetProperty(u => u.IsActive, false));

// Use ExecuteDelete for bulk deletes
await context.Logs
    .Where(l => l.CreatedAt < DateTime.UtcNow.AddDays(-30))
    .ExecuteDeleteAsync();

// Compiled queries for hot paths
private static readonly Func<AppDbContext, Guid, Task<User?>> GetUserById =
    EF.CompileAsyncQuery((AppDbContext context, Guid id) =>
        context.Users.FirstOrDefault(u => u.Id == id));
```

## EF Core 10 Features

```csharp
// Named query filters - define multiple filters
modelBuilder.Entity<Order>().HasQueryFilter(o => o.Status != OrderStatus.Deleted);
modelBuilder.Entity<Order>().HasQueryFilter("active", o => o.IsActive);

// Enable/disable filters dynamically
context.Orders.IgnoreQueryFilters().ToList(); // Ignore all
context.Orders.IgnoreQueryFilter("active").ToList(); // Ignore specific

// Vector search (for AI scenarios)
var similar = await context.Products
    .OrderBy(p => EF.Functions.VectorDistance(p.Embedding, queryVector))
    .Take(10)
    .ToListAsync();
```

# Testing Reference Guide

## Unit Testing with xUnit

```csharp
public class UserServiceTests
{
    private readonly Mock<IUserRepository> _mockRepo;
    private readonly UserService _service;
    
    public UserServiceTests()
    {
        _mockRepo = new Mock<IUserRepository>();
        _service = new UserService(_mockRepo.Object);
    }
    
    [Fact]
    public async Task GetByIdAsync_ReturnsUser_WhenUserExists()
    {
        var userId = Guid.NewGuid();
        var expectedUser = new User { Id = userId, Email = "test@example.com" };
        _mockRepo.Setup(r => r.GetByIdAsync(userId, It.IsAny<CancellationToken>()))
                 .ReturnsAsync(expectedUser);
                 
        var result = await _service.GetByIdAsync(userId);
        
        result.Should().NotBeNull();
        result!.Email.Should().Be("test@example.com");
    }
    
    [Theory]
    [InlineData("")]
    [InlineData("invalid-email")]
    [InlineData(null)]
    public async Task CreateAsync_Throws_WhenEmailIsInvalid(string? email)
    {
        var request = new CreateUserRequest { Email = email! };
        
        await Assert.ThrowsAsync<ValidationException>(() => _service.CreateAsync(request));
    }
}
```

## Integration Testing

```csharp
public class ApiIntegrationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly HttpClient _client;
    private readonly WebApplicationFactory<Program> _factory;
    
    public ApiIntegrationTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureServices(services =>
            {
                // Replace real DB with test container
                services.RemoveAll<DbContextOptions<AppDbContext>>();
                services.AddDbContext<AppDbContext>(options =>
                    options.UseNpgsql(_testContainer.GetConnectionString()));
            });
        });
        _client = _factory.CreateClient();
    }
    
    [Fact]
    public async Task GetUser_Returns200_WhenUserExists()
    {
        var response = await _client.GetAsync("/api/users/123e4567-e89b-12d3-a456-426614174000");
        response.StatusCode.Should().Be(HttpStatusCode.OK);
    }
}
```

## TestContainers

```csharp
public class DatabaseFixture : IAsyncLifetime
{
    public PostgreSqlContainer PostgresContainer { get; private set; } = null!;
    
    public async Task InitializeAsync()
    {
        PostgresContainer = new PostgreSqlBuilder()
            .WithDatabase("testdb")
            .WithUsername("test")
            .WithPassword("test")
            .Build();
        await PostgresContainer.StartAsync();
    }
    
    public async Task DisposeAsync() => await PostgresContainer.DisposeAsync();
}
```

## Architecture Testing (NetArchTest)

```csharp
public class ArchitectureTests
{
    private readonly Assembly _domainAssembly = typeof(DomainEntity).Assembly;
    private readonly Assembly _applicationAssembly = typeof(ICommandHandler<>).Assembly;
    
    [Fact]
    public void Domain_Should_Not_Depend_On_Application()
    {
        var result = Types.InCurrentDomain()
            .That().ResideInAssembly(_domainAssembly)
            .Should().NotDependOnAny(_applicationAssembly)
            .GetResult();
            
        result.IsSuccessful.Should().BeTrue();
    }
    
    [Fact]
    public void Controllers_Should_Have_ControllerSuffix()
    {
        var result = Types.InCurrentDomain()
            .That().Inherit(typeof(ControllerBase))
            .Should().HaveNameEndingWith("Controller")
            .GetResult();
            
        result.IsSuccessful.Should().BeTrue();
    }
}
```

## Mutation Testing (Stryker)

```bash
# Install Stryker
dotnet tool install -g dotnet-stryker

# Run mutation testing
dotnet stryker --break-at 80
```

## BDD with SpecFlow (or Verify for snapshots)

```csharp
[Fact]
public async Task GetUser_ShouldReturnExpectedJson()
{
    var response = await _client.GetAsync("/api/users/1");
    var content = await response.Content.ReadAsStringAsync();
    
    await Verify(content);
}
```

## Performance Testing with NBomber

```csharp
var scenario = Scenario.Create("api_load", async context =>
{
    var response = await httpClient.GetAsync("/api/users");
    return response.IsSuccessStatusCode ? Response.Ok() : Response.Fail();
})
.WithLoadSimulations(
    Simulation.Inject(rate: 100, interval: TimeSpan.FromSeconds(1), during: TimeSpan.FromMinutes(1))
);

NBomberRunner.RegisterScenarios(scenario).Run();
```

## Test Organization

```
tests/
├── UnitTests/
│   ├── Domain.Tests/
│   ├── Application.Tests/
│   └── Infrastructure.Tests/
├── IntegrationTests/
│   └── Api.IntegrationTests/
├── ArchitectureTests/
│   └── Architecture.Tests/
└── PerformanceTests/
    └── Load.Tests/
```

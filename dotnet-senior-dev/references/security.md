# Security Best Practices Reference

## Authentication & Authorization

### JWT Bearer
```csharp
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.Authority = "https://identity-server";
        options.Audience = "api-audience";
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ClockSkew = TimeSpan.Zero
        };
    });

builder.Services.AddAuthorization(options =>
{
    options.AddPolicy("AdminOnly", policy => policy.RequireRole("Admin"));
    options.AddPolicy("CanReadOrders", policy => policy.RequireClaim("permission", "orders:read"));
});

app.UseAuthentication();
app.UseAuthorization();
```

### Policy-Based Authorization
```csharp
public class MinimumAgeRequirement : IAuthorizationRequirement
{
    public int MinimumAge { get; }
    public MinimumAgeRequirement(int minimumAge) => MinimumAge = minimumAge;
}

public class MinimumAgeHandler : AuthorizationHandler<MinimumAgeRequirement>
{
    protected override Task HandleRequirementAsync(AuthorizationHandlerContext context, MinimumAgeRequirement requirement)
    {
        var dateOfBirthClaim = context.User.FindFirst("DateOfBirth")?.Value;
        if (DateTime.TryParse(dateOfBirthClaim, out var dateOfBirth))
        {
            var age = DateTime.Today.Year - dateOfBirth.Year;
            if (age >= requirement.MinimumAge)
                context.Succeed(requirement);
        }
        return Task.CompletedTask;
    }
}
```

## Input Validation

```csharp
public class CreateUserRequest
{
    [Required]
    [EmailAddress]
    public string Email { get; set; } = string.Empty;
    
    [Required]
    [StringLength(100, MinimumLength = 8)]
    [RegularExpression(@"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+$")]
    public string Password { get; set; } = string.Empty;
}

// FluentValidation for complex rules
public class CreateUserValidator : AbstractValidator<CreateUserRequest>
{
    public CreateUserValidator()
    {
        RuleFor(x => x.Email).NotEmpty().EmailAddress();
        RuleFor(x => x.Password).NotEmpty().MinimumLength(8)
            .Matches(@"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+$");
    }
}
```

## HTTPS & Security Headers

```csharp
app.UseHsts();
app.UseHttpsRedirection();

// Security headers middleware
app.Use(async (context, next) =>
{
    context.Response.Headers.Append("X-Content-Type-Options", "nosniff");
    context.Response.Headers.Append("X-Frame-Options", "DENY");
    context.Response.Headers.Append("Content-Security-Policy", "default-src 'self'");
    context.Response.Headers.Append("Referrer-Policy", "strict-origin-when-cross-origin");
    await next();
});
```

## Data Protection

```csharp
builder.Services.AddDataProtection()
    .PersistKeysToDbContext<DataProtectionDbContext>()
    .ProtectKeysWithAzureKeyVaultKey(new Uri("https://vault.vault.azure.net/keys/dataprotection"), new DefaultAzureCredential());
```

## Secrets Management

```csharp
// Development: User Secrets
// Production: Azure Key Vault or AWS Secrets Manager
if (builder.Environment.IsDevelopment())
{
    builder.Configuration.AddUserSecrets<Program>();
}
else
{
    builder.Configuration.AddAzureKeyVault(
        new Uri($"https://{builder.Configuration["KeyVaultName"]}.vault.azure.net/"),
        new DefaultAzureCredential());
}
```

## SQL Injection Prevention

```csharp
// NEVER: String concatenation in SQL
var sql = $"SELECT * FROM Users WHERE Email = '{email}'"; // DANGEROUS

// ALWAYS: Parameterized queries
var user = await context.Users
    .FromSqlInterpolated($"SELECT * FROM Users WHERE Email = {email}")
    .FirstOrDefaultAsync();

// Or use LINQ/EF Core which is inherently safe
var user = await context.Users.FirstOrDefaultAsync(u => u.Email == email);
```

## CORS Configuration

```csharp
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowedOrigins", policy =>
    {
        policy.WithOrigins("https://trusted-app.com")
              .WithMethods("GET", "POST")
              .WithHeaders("Content-Type", "Authorization")
              .AllowCredentials();
    });
});

app.UseCors("AllowedOrigins");
```

## Anti-Forgery

```csharp
// For MVC/Blazor forms
builder.Services.AddAntiforgery();

// Validate on state-changing operations
[HttpPost]
[ValidateAntiForgeryToken]
public IActionResult UpdateProfile(ProfileModel model) { }
```

## File Upload Security

```csharp
public async Task<IActionResult> Upload(IFormFile file)
{
    // Validate file extension
    var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
    var allowedExtensions = new[] { ".jpg", ".jpeg", ".png", ".pdf" };
    if (!allowedExtensions.Contains(extension))
        return BadRequest("Invalid file type");
    
    // Validate file size
    if (file.Length > 10 * 1024 * 1024)
        return BadRequest("File too large");
    
    // Validate content type
    if (!file.ContentType.StartsWith("image/") && file.ContentType != "application/pdf")
        return BadRequest("Invalid content type");
    
    // Save with random name, not original
    var fileName = $"{Guid.NewGuid()}{extension}";
    var path = Path.Combine(_uploadPath, fileName);
    await using var stream = File.Create(path);
    await file.CopyToAsync(stream);
    
    return Ok(new { FileName = fileName });
}
```

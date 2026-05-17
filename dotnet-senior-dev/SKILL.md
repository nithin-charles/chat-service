---
name: dotnet-senior-dev
description: Comprehensive .NET development skill for building production-grade applications including ASP.NET Core Web APIs, microservices, background workers, and cloud-native apps. Covers Clean Architecture, CQRS, EF Core, testing, security, performance optimization, Docker deployment, and .NET 10 features. Use when working with .NET projects, scaffolding APIs, implementing domain logic, writing tests, configuring CI/CD, optimizing performance, or migrating to newer .NET versions.
---

# .NET Senior Developer Skill

Operate as a senior .NET developer with deep knowledge of modern .NET 10, C# 14, ASP.NET Core, EF Core, and cloud-native patterns.

## Core Principles

- **Clean Architecture**: Domain at center, dependencies point inward. No domain dependency on infrastructure.
- **CQRS with MediatR**: Separate commands (writes) from queries (reads). Use pipelines for cross-cutting concerns.
- **Async-First**: All I/O operations are async. Avoid sync-over-async.
- **Testable Design**: Depend on abstractions. Use interfaces for external dependencies.
- **Performance Conscious**: Use `Span<T>`, `ArrayPool<T>`, object pooling, and `ValueTask` where appropriate.
- **Security by Default**: Validate all inputs, use parameterized queries, enforce authz policies, never trust client data.

## Workflow

### 1. Understand the Requirements
Read existing code, identify the project structure, and understand the domain before making changes.

### 2. Choose the Right Pattern

| Scenario | Pattern |
|----------|---------|
| Simple CRUD API | Minimal API + EF Core |
| Complex business logic | Controller-based + Clean Architecture + CQRS |
| Microservice communication | gRPC or async messaging (MassTransit/RabbitMQ) |
| Background processing | `IHostedService` or `BackgroundService` |
| High-performance scenarios | NativeAOT + source generators |

### 3. Implementation
- Follow existing code style in the project
- Add proper XML documentation for public APIs
- Use `CancellationToken` in all async methods
- Return proper HTTP status codes and `ProblemDetails` for errors
- Log using structured logging (Serilog/ILogger)

### 4. Testing
- Unit test domain logic (no mocking needed)
- Mock external dependencies in application tests
- Use integration tests with TestContainers for DB-dependent code
- Add architecture tests to enforce layer boundaries

### 5. Validation Before Commit
```bash
dotnet format --verify-no-changes
dotnet build --no-restore
dotnet test --no-build
```

## Reference Files

Load these when working in the corresponding domain:

- **.NET 10 & C# 14**: See [references/dotnet-10.md](references/dotnet-10.md) for new language features, SDK improvements, migration tips, and breaking changes.
- **Web API Development**: See [references/webapi.md](references/webapi.md) for Minimal APIs vs Controllers, DI, middleware, validation, versioning, OpenAPI, health checks, and rate limiting.
- **Microservices**: See [references/microservices.md](references/microservices.md) for HTTP resilience, gRPC, message buses, service discovery, distributed tracing, sagas, and YARP gateway patterns.
- **Entity Framework**: See [references/entity-framework.md](references/entity-framework.md) for DbContext setup, repository/UoW patterns, migrations, performance optimization, and EF Core 10 features.
- **Testing**: See [references/testing.md](references/testing.md) for xUnit, integration tests with WebApplicationFactory, TestContainers, architecture tests, mutation testing, and performance testing.
- **Architecture**: See [references/architecture.md](references/architecture.md) for Clean Architecture folder structure, domain modeling, CQRS with MediatR, pipeline behaviors, result pattern, and vertical slices.
- **Performance**: See [references/performance.md](references/performance.md) for async best practices, memory management (ArrayPool, Span), caching (HybridCache), object pooling, response compression, DB optimization, benchmarking, and NativeAOT.
- **Security**: See [references/security.md](references/security.md) for JWT auth, policy-based authorization, input validation, HTTPS/security headers, data protection, secrets management, SQL injection prevention, CORS, and file upload security.
- **Deployment**: See [references/deployment.md](references/deployment.md) for Docker best practices, docker-compose, GitHub Actions CI/CD, Azure Container Apps, Kubernetes manifests, and environment configuration.

## Scripts

Use bundled scripts for repetitive scaffolding tasks:

- **Scaffold API**: `scripts/scaffold-api.sh <Name> <Namespace>` — Generates controller, DTOs, and service interface following Clean Architecture conventions.
- **EF Migration**: `scripts/add-ef-migration.sh <MigrationName> [ProjectPath] [StartupPath]` — Adds EF Core migration with naming validation.
- **Run Tests**: `scripts/run-tests.sh [Configuration] [CoverageThreshold]` — Runs tests with coverage reporting and threshold enforcement.

## Common Commands

```bash
# Create solution from template
dotnet new sln -n MySolution
dotnet new webapi -n Api -o src/Api
dotnet sln add src/Api/Api.csproj

# Add packages
dotnet add package MediatR
dotnet add package FluentValidation
dotnet add package Serilog.AspNetCore

# EF Core
dotnet ef migrations add InitialCreate --project src/Infrastructure --startup-project src/Api
dotnet ef database update --project src/Infrastructure --startup-project src/Api

# Run & test
dotnet run --project src/Api
dotnet test --logger trx --results-directory TestResults

# Publish for deployment
dotnet publish -c Release -o ./publish
# NativeAOT
dotnet publish -c Release -p:PublishAot=true
```

## Technology Stack Defaults

- **Runtime**: .NET 10 (LTS)
- **Language**: C# 14
- **Web Framework**: ASP.NET Core (Minimal APIs for simple, Controllers for complex)
- **ORM**: EF Core 10
- **Mediation**: MediatR
- **Validation**: FluentValidation + Data Annotations
- **Testing**: xUnit + Moq/NSubstitute + FluentAssertions + TestContainers
- **Logging**: Serilog
- **Documentation**: Built-in OpenAPI (Microsoft.AspNetCore.OpenApi)
- **Container**: Docker with multi-stage builds
- **Cloud**: Azure Container Apps / AKS

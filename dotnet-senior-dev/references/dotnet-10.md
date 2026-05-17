# .NET 10 Reference Guide

## Overview
.NET 10 is an LTS release (supported until November 2028). It ships with C# 14, F# 10, and major performance/security improvements.

## C# 14 Language Features

### Extension Members
Define extension methods, properties, and operators using extension blocks:

```csharp
public extension class StringExtensions for string
{
    public bool IsNullOrEmpty() => string.IsNullOrEmpty(this);
    
    public int WordCount => this.Split(' ').Length;
}
```

### Field-Backed Properties
Use the `field` keyword for auto-properties with custom logic:

```csharp
public string Name
{
    get => field;
    set => field = value?.Trim() ?? string.Empty;
}
```

### Nullable-Conditional Assignment
```csharp
obj?.Property = value; // Only assigns if obj is not null
```

### Implicit Span<T> Conversions
```csharp
Span<byte> span = new byte[10];
ReadOnlySpan<byte> roSpan = span; // Implicit conversion
```

### Unbound Generics in nameof
```csharp
string name = nameof(List<>); // "List"
```

### Partial Events and Constructors
```csharp
public partial class MyClass
{
    public partial event EventHandler MyEvent;
    public partial MyClass(); // Partial constructor
}
```

## SDK & CLI Improvements

### File-Based Apps (No .csproj needed)
```bash
# Run a single C# file directly
dotnet run tool.cs
```

```csharp
#:package Newtonsoft.Json
#:property PublishAot true

using Newtonsoft.Json;
Console.WriteLine("Hello from file-based app!");
```

### One-Shot Tool Execution
```bash
# Run tool without installing (like npx)
dotnet tool exec dotnet-ef -- migrations add Initial
dnx dotnet-ef -- migrations add Initial  # shorthand
```

### Container Publishing Without Dockerfile
```bash
dotnet publish -p:PublishProfile=Container
```

### NuGet Security
```bash
# Auto-update vulnerable packages
dotnet package update --vulnerable
```

### New SLNX Format
XML-based solution files that are easier to edit and merge:
```xml
<Solution>
  <Project Path="src/App/App.csproj" />
</Solution>
```

## Runtime & Library Improvements

### Performance
- JIT compiler optimizations (loop inversion, stack allocation)
- AVX10.2 and Arm64 SVE hardware acceleration
- NativeAOT size reductions and faster startup
- Reduced GC pauses

### Cryptography
- Post-quantum cryptography: ML-DSA, ML-KEM, HashML-DSA
- AES KeyWrap with Padding
- Composite ML-DSA hybrids

### Networking
- Simplified `WebSocketStream` API
- TLS 1.3 support on macOS
- Reduced HTTP/socket allocations

### JSON Serialization
- Disallow duplicate JSON properties
- `PipeReader` support for high-performance scenarios
- Stricter default deserialization settings

## EF Core 10
- Named query filters (multiple filters per entity, toggle on/off)
- Vector search support
- Native JSON handling improvements
- Enhanced Azure Cosmos DB support
- LINQ query enhancements

## ASP.NET Core 10
- OpenAPI 3.1 support
- Passkey authentication
- Stronger form validation
- NativeAOT enhancements for web APIs
- Improved diagnostics and security

## Breaking Changes
- `field` keyword is now reserved (conflicts with existing identifiers named `field`)
- NuGet audit removes unused package references by default
- MSBuild tasks unified between VS and dotnet CLI

## Migration Tips
1. Run `dotnet outdated` to check package compatibility
2. Enable `<NuGetAudit>true</NuGetAudit>` to catch vulnerabilities
3. Test NativeAOT compilation early if targeting AOT
4. Update SLN files to SLNX format for better merge conflicts

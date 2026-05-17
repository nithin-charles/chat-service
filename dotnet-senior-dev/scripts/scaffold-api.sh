#!/bin/bash
set -e

# scaffold-api.sh - Scaffold a new API controller, service, and DTOs following Clean Architecture

NAME=$1
NAMESPACE=$2

if [ -z "$NAME" ] || [ -z "$NAMESPACE" ]; then
    echo "Usage: scaffold-api.sh <Name> <Namespace>"
    echo "Example: scaffold-api.sh Order MyApp.Api"
    exit 1
fi

LOWER_NAME=$(echo "$NAME" | tr '[:upper:]' '[:lower:]')
PLURAL_NAME="${NAME}s"
LOWER_PLURAL="${LOWER_NAME}s"

echo "Scaffolding $NAME API components..."

# Controller
cat > "${NAME}Controller.cs" <<EOF
using Microsoft.AspNetCore.Mvc;

namespace ${NAMESPACE}.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ${PLURAL_NAME}Controller : ControllerBase
{
    private readonly I${NAME}Service _service;

    public ${PLURAL_NAME}Controller(I${NAME}Service service)
    {
        _service = service;
    }

    [HttpGet("{id:guid}")]
    [ProducesResponseType(typeof(${NAME}Dto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<${NAME}Dto>> GetById(Guid id, CancellationToken ct)
    {
        var result = await _service.GetByIdAsync(id, ct);
        return result is null ? NotFound() : Ok(result);
    }

    [HttpGet]
    [ProducesResponseType(typeof(List<${NAME}Dto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<List<${NAME}Dto>>> GetAll(CancellationToken ct)
    {
        var results = await _service.GetAllAsync(ct);
        return Ok(results);
    }

    [HttpPost]
    [ProducesResponseType(typeof(Guid), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<Guid>> Create([FromBody] Create${NAME}Request request, CancellationToken ct)
    {
        var id = await _service.CreateAsync(request, ct);
        return CreatedAtAction(nameof(GetById), new { id }, id);
    }

    [HttpPut("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Update(Guid id, [FromBody] Update${NAME}Request request, CancellationToken ct)
    {
        await _service.UpdateAsync(id, request, ct);
        return NoContent();
    }

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await _service.DeleteAsync(id, ct);
        return NoContent();
    }
}
EOF

# DTOs
cat > "${NAME}Dtos.cs" <<EOF
namespace ${NAMESPACE}.Contracts;

public record ${NAME}Dto(Guid Id, string Name, DateTime CreatedAt);

public record Create${NAME}Request(string Name);

public record Update${NAME}Request(string Name);
EOF

# Service Interface
cat > "I${NAME}Service.cs" <<EOF
namespace ${NAMESPACE}.Services;

public interface I${NAME}Service
{
    Task<${NAME}Dto?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<IReadOnlyList<${NAME}Dto>> GetAllAsync(CancellationToken ct = default);
    Task<Guid> CreateAsync(Create${NAME}Request request, CancellationToken ct = default);
    Task UpdateAsync(Guid id, Update${NAME}Request request, CancellationToken ct = default);
    Task DeleteAsync(Guid id, CancellationToken ct = default);
}
EOF

echo "Created:"
echo "  - ${NAME}Controller.cs"
echo "  - ${NAME}Dtos.cs"
echo "  - I${NAME}Service.cs"
echo ""
echo "Next steps:"
echo "  1. Implement I${NAME}Service in your Application/Infrastructure layer"
echo "  2. Add FluentValidation validators for requests"
echo "  3. Register service in DI container"

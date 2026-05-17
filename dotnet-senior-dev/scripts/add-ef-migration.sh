#!/bin/bash
set -e

# add-ef-migration.sh - Add EF Core migration with validation and naming conventions

MIGRATION_NAME=$1
PROJECT_PATH=${2:-"src/Infrastructure"}
STARTUP_PATH=${3:-"src/Api"}

if [ -z "$MIGRATION_NAME" ]; then
    echo "Usage: add-ef-migration.sh <MigrationName> [ProjectPath] [StartupPath]"
    echo "Example: add-ef-migration.sh AddUserProfileTable"
    exit 1
fi

# Validate naming convention (PascalCase, descriptive)
if ! echo "$MIGRATION_NAME" | grep -qE '^[A-Z][a-zA-Z0-9]+$'; then
    echo "Warning: Migration name should be PascalCase and descriptive."
    echo "Good examples: AddUserProfileTable, RenameOrderStatusColumn"
    echo "Bad examples: migration1, fix, temp"
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for pending model changes
echo "Checking for pending model changes..."
if ! dotnet ef migrations has-pending-model-changes --project "$PROJECT_PATH" --startup-project "$STARTUP_PATH" 2>/dev/null; then
    echo "Warning: Could not verify pending changes or no changes detected."
fi

# Add migration
echo "Adding migration: $MIGRATION_NAME"
dotnet ef migrations add "$MIGRATION_NAME" \
    --project "$PROJECT_PATH" \
    --startup-project "$STARTUP_PATH" \
    --verbose

echo ""
echo "Migration added successfully. Review the generated files before applying."
echo "To apply: dotnet ef database update --project $PROJECT_PATH --startup-project $STARTUP_PATH"

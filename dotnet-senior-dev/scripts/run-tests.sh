#!/bin/bash
set -e

# run-tests.sh - Run all tests with coverage and reporting

CONFIGURATION=${1:-Release}
COVERAGE_THRESHOLD=${2:-80}

echo "Running tests with configuration: $CONFIGURATION"

# Run tests with coverage
dotnet test \
    --configuration "$CONFIGURATION" \
    --no-build \
    --verbosity normal \
    --collect:"XPlat Code Coverage" \
    --results-directory ./TestResults \
    --logger trx \
    --logger "console;verbosity=detailed"

# Generate coverage report if reportgenerator is available
if command -v reportgenerator &> /dev/null; then
    echo "Generating coverage report..."
    reportgenerator \
        -reports:"./TestResults/**/coverage.cobertura.xml" \
        -targetdir:"./TestResults/CoverageReport" \
        -reporttypes:"Html;Cobertura;MarkdownSummaryGithub"
    
    echo "Coverage report generated at: ./TestResults/CoverageReport/index.html"
    
    # Check threshold
    if [ -f "./TestResults/CoverageReport/Summary.txt" ]; then
        COVERAGE=$(grep -oP 'Line coverage: \K[0-9.]+' ./TestResults/CoverageReport/Summary.txt || echo "0")
        echo "Line coverage: ${COVERAGE}%"
        
        if (( $(echo "$COVERAGE < $COVERAGE_THRESHOLD" | bc -l) )); then
            echo "Error: Coverage ${COVERAGE}% is below threshold ${COVERAGE_THRESHOLD}%"
            exit 1
        fi
    fi
else
    echo "Install reportgenerator for coverage reports: dotnet tool install -g dotnet-reportgenerator-globaltool"
fi

echo "Tests completed successfully."


#!/bin/bash

echo "================================"
echo " M.I.O.R Academy Smoke Test"
echo "================================"

FAILED=0

echo ""
echo "Testing Backend Health..."

if curl -fsS http://localhost:3001/health; then
    echo "BACKEND: PASSED"
else
    echo "BACKEND: FAILED"
    FAILED=1
fi

echo ""
echo "Testing Frontend..."

if curl -fsS http://localhost:8081/ > /dev/null; then
    echo "FRONTEND: PASSED"
else
    echo "FRONTEND: FAILED"
    FAILED=1
fi

echo ""

if [ "$FAILED" -eq 0 ]; then
    echo "RESULT: PASSED"
    exit 0
else
    echo "RESULT: FAILED"
    exit 1
fi

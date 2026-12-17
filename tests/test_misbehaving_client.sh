#!/usr/bin/env bash
#
# Verifies that a client which connects and then closes without sending
# anything (e.g. `nc -U` closing immediately) does not take down the server.
# After that misbehaving connection, a well-behaved client must still get a
# correct echo response, and the server process must still be alive
# throughout.

set -u

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_ROOT=$(cd "$SCRIPT_DIR/.." && pwd)
SOCKET_PATH="/tmp/my_socket"

SERVER_PID=""
FAILED=0

cleanup() {
  if [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null; then
    kill "$SERVER_PID" 2>/dev/null
    wait "$SERVER_PID" 2>/dev/null
  fi
  rm -f "$SOCKET_PATH"
}
trap cleanup EXIT

fail() {
  echo "FAIL: $1"
  FAILED=1
}

# Clean up any leftover socket from a previous run.
rm -f "$SOCKET_PATH"

cd "$PROJECT_ROOT" || { echo "FAIL: could not cd to project root"; exit 1; }

echo "Building project..."
if ! ./build.sh; then
  echo "FAIL: build.sh failed"
  exit 1
fi

if [ ! -x build/server ] || [ ! -x build/client ]; then
  echo "FAIL: build/server or build/client not found after build"
  exit 1
fi

echo "Starting server..."
./build/server &
SERVER_PID=$!

# Give the server a moment to bind and start listening.
sleep 0.3

if ! kill -0 "$SERVER_PID" 2>/dev/null; then
  fail "server did not start"
  exit 1
fi

echo "Connecting a misbehaving client (connects, sends nothing, closes)..."
timeout 1 nc -U "$SOCKET_PATH" < /dev/null

if ! kill -0 "$SERVER_PID" 2>/dev/null; then
  fail "server died after misbehaving client disconnected"
fi

echo "Running a well-behaved client..."
CLIENT_OUTPUT=$(./build/client 2>&1)
echo "$CLIENT_OUTPUT"

if ! echo "$CLIENT_OUTPUT" | grep -q "Hello, Client! I received: Hello, Server!"; then
  fail "client did not receive the expected echo response"
fi

if ! kill -0 "$SERVER_PID" 2>/dev/null; then
  fail "server died after serving the well-behaved client"
fi

if [ "$FAILED" -eq 0 ]; then
  echo "PASS: server survived a misbehaving client and still served a normal client correctly"
  exit 0
else
  echo "FAIL: see above"
  exit 1
fi

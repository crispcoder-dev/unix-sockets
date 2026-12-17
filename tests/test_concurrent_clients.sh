#!/usr/bin/env bash
#
# Verifies that the server, despite being single-threaded/blocking, survives
# and correctly serves many clients that connect at roughly the same time.
# The clients queue up on the listen() backlog and get served serially; this
# just checks every one of them eventually gets the correct echo response
# and that the server process is still alive afterward.
#
# This test can fail even when the server is working correctly. The
# server sends its echo as two separate write() calls (the prefix, then
# the echoed bytes). client.cpp does one read() and exits on whatever
# arrives first. Unix domain stream sockets don't preserve write
# boundaries, so under load those two writes sometimes land as two
# separate reads, and a client prints only the first partial chunk. The
# server stays up either way - the problem is in client.cpp's read loop.
# Not fixed here; the fix would be having the client keep reading until
# it has the full response.

set -u

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_ROOT=$(cd "$SCRIPT_DIR/.." && pwd)
SOCKET_PATH="/tmp/my_socket"
NUM_CLIENTS=20

SERVER_PID=""
OUT_DIR=""
FAILED=0

cleanup() {
  if [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null; then
    kill "$SERVER_PID" 2>/dev/null
    wait "$SERVER_PID" 2>/dev/null
  fi
  rm -f "$SOCKET_PATH"
  if [ -n "$OUT_DIR" ] && [ -d "$OUT_DIR" ]; then
    rm -rf "$OUT_DIR"
  fi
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

OUT_DIR=$(mktemp -d /tmp/unix_sockets_test.XXXXXX)

echo "Starting server..."
./build/server &
SERVER_PID=$!

# Give the server a moment to bind and start listening.
sleep 0.3

if ! kill -0 "$SERVER_PID" 2>/dev/null; then
  fail "server did not start"
  exit 1
fi

echo "Launching $NUM_CLIENTS concurrent clients..."
CLIENT_PIDS=()
for i in $(seq 1 "$NUM_CLIENTS"); do
  ./build/client > "$OUT_DIR/client_$i.out" 2>&1 &
  CLIENT_PIDS+=("$!")
done

# Wait only for the client jobs, not the backgrounded server.
for pid in "${CLIENT_PIDS[@]}"; do
  wait "$pid"
done

echo "Checking client outputs..."
OK_COUNT=0
FAIL_COUNT=0
for i in $(seq 1 "$NUM_CLIENTS"); do
  OUT_FILE="$OUT_DIR/client_$i.out"
  if [ -f "$OUT_FILE" ] && grep -q "Hello, Client! I received: Hello, Server!" "$OUT_FILE"; then
    OK_COUNT=$((OK_COUNT + 1))
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    echo "  client $i: FAIL (output: $(cat "$OUT_FILE" 2>/dev/null))"
  fi
done

echo "Clients OK: $OK_COUNT, FAIL: $FAIL_COUNT (out of $NUM_CLIENTS)"
if [ "$FAIL_COUNT" -ne 0 ]; then
  fail "$FAIL_COUNT client(s) did not get the expected echo response"
fi

if ! kill -0 "$SERVER_PID" 2>/dev/null; then
  fail "server died after serving concurrent clients"
fi

if [ "$FAILED" -eq 0 ]; then
  echo "PASS: server survived $NUM_CLIENTS concurrent clients and served all of them correctly"
  exit 0
else
  echo "FAIL: see above"
  exit 1
fi

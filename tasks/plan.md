# Implementation Plan: Sender deadline and socket options

## Overview

Two defects stay, both in the sender. `sendAll` checks `SEND_TIMEOUT_MS` before `client_.write`, and that `write` can run until the peer stops accepting, while `senderTask` still holds a `CameraFrame`. Separately, `begin` calls `setNoDelay` and `setTimeout` before a descriptor exists, so neither option reaches the socket that carries frames, and `include/AppConfig.h:188-193` says the opposite. The fix stays inside `src/TcpFrameSender.cpp`, plus that comment. No file is split. No constant value changes. No pin, wire, or dependency change. The agent does not flash.

Review order by leverage is CR-2, then CC-1. Implementation order is the same after a host pin: bound the send first, then slide the options and correct the comment so the comment describes the final loop. Detail is in `tasks/REVIEW.md`. The skeptic file wins over the other notes.

## Architecture Decisions

- Modular firmware, not Clean Architecture, not hexagonal ports, not full tactical DDD. One board, one binary, one TCP JPEG client. `cameraTask` and `senderTask` are the transaction script. `LatestFrameSlot` is the one policy object. A send port would have one adapter, the `WiFiClient` already at `include/TcpFrameSender.h:35`. A second header for `AppConfig.h` cannot be flashed alone and would split asserts that cross the cut. The extract set is empty. Revisit only if a second transport or a second board is actually in this repo.
- `lib/` stays the hardware-free kernel that `71e0ef4` already split: `frame_protocol`, `timing`, `log_level`. Framing calls stay `frame_protocol::`. `main.cpp` stays the composition root. `CameraFrame`, `CameraPins`, and `LatestFrameSlot` stay where they are.
- The WiFi station stays inside `TcpFrameSender`. The skeptic dropped that split. One `backoff_` and one `disconnect()` path cover station loss and a failed frame.
- CR-2 is a change to how `sendAll` waits, not a new type. CC-1 is Slide Statements, not a new type. `TCP_NODELAY` becoming actually set is the intended effect of the call that is already in `begin`. It is not a license to merge the two prefix writes.
- Verification commands are only `just test` and, on a firmware edit, `just build`. Do not flash. Do not run `just monitor`, `just flash`, or `just deploy`.

## Dependency graph

```text
Task 1  Pin host characterization
    └── Task 2  Bound each send attempt
            └── Task 3  Slide socket options after connect
```

Task 2 and Task 3 both edit `src/TcpFrameSender.cpp`. They stay sequential. Task 3 is the only edit to `include/AppConfig.h`, and it runs after the loop it describes exists.

## Task List

### Phase 1: Host pin

- [ ] Task 1: Pin host characterization

### Phase 2: Send deadline

- [ ] Task 2: Bound each send attempt

### Checkpoint: After tasks 1-2

- [ ] `just test` passes
- [ ] `just build` passes
- [ ] `sendAll` no longer calls `client_.write`
- [ ] No new type and no new file
- [ ] `include/AppConfig.h:188-193` is still the old sentence; Task 3 replaces it
- [ ] Human review before Task 3

### Phase 3: Socket options

- [ ] Task 3: Slide socket options after connect

### Checkpoint: After task 3

- [ ] `just test` passes
- [ ] `just build` passes
- [ ] `begin` does not call `setNoDelay` or `setTimeout`
- [ ] Both calls sit on the success path of `ensureTcpConnected`
- [ ] The comment at `include/AppConfig.h:188-193` matches that order and does not call `setTimeout` the send cap
- [ ] The 20-byte prefix expectation is unchanged
- [ ] Ready for review

## Task 1: Pin host characterization

**Description:** Confirm the host pin before either sender edit. The logic that can move already lives in `lib/frame_protocol`, `lib/timing`, and `lib/log_level`, and the three native tests already characterize it. This plan does not move that logic. A characterization test for `sendAll`, `setNoDelay`, or `setTimeout` cannot exist off-device: those calls need `WiFiClient`, `platformio.ini:33` sets `test_build_src = false`, and a fake `Client` is the one-implementation port `tasks/review-notes/10-skeptic.md` forbids. Behavior-preserving, no pin change, no wire change, no new dependency.

**Acceptance criteria:**

- [ ] `just test` passes on the untouched tree
- [ ] No file is added or edited under `test/`, `lib/`, `include/`, or `src/`
- [ ] The three `lib/` headers still include only `stdint.h` or `stddef.h`

**Verification:**

- [ ] Tests pass: `just test`
- [ ] Manual check: the 20-byte test still expects magic `4A 50 47 44` and camera id `00 00 00 0A` after the 16-byte header (`test/test_frame_protocol/test_frame_protocol.cpp:141-154`)

**Dependencies:** None

**Files likely touched:**

- None

**Estimated scope:** XS (no file)

## Task 2: Bound each send attempt

**Description:** Close CR-2 inside `TcpFrameSender::sendAll` only. Replace `client_.write` with one `send(client_.fd(), ..., MSG_DONTWAIT)` per loop pass. Store that return in a signed integer before any conversion to `size_t`. Advance `sent` only when the count is positive. On `EAGAIN` or `EWOULDBLOCK`, do not advance, wait `vTaskDelay(pdMS_TO_TICKS(5))`, and loop so the `millis` test runs again. On any other negative `errno`, return false and do not write that offset again. On a 0 return, do not advance, wait 5 ms, and re-check the deadline. Keep the `connected()` test, `kSendChunkSize` of 4096, and the `SEND_TIMEOUT_MS` compare. Do not call `client_.stop()` here; `sendFrame` already calls `disconnect()` on false. Do not edit `include/AppConfig.h` in this task. Do not add a type. If `send`, `MSG_DONTWAIT`, or `errno` is not visible, include `lwip/sockets.h` and `errno.h` from this cpp, the same headers `WiFiClient.cpp` uses. That is not a new `lib_deps` entry. Behavior-preserving, no pin change, no wire change, no new dependency. The one runtime delta is that a peer which keeps accepting bytes can no longer stay inside a single `write`, and a hard `send` error no longer retries an offset the core may already have handed to TCP.

**Acceptance criteria:**

- [ ] `sendAll` does not call `client_.write`
- [ ] A positive `send` advances `sent` by that count only; a 0 or a negative return does not advance `sent`; `EAGAIN` and `EWOULDBLOCK` wait 5 ms; any other `errno` returns false
- [ ] `sendFrame` still writes header, then camera id, then payload, and still `disconnect()`s when `sendAll` returns false

**Verification:**

- [ ] Tests pass: `just test`
- [ ] Build succeeds: `just build`
- [ ] Manual check: read `sendAll` and `sendFrame`. No new type. `sequence_++` still at `src/TcpFrameSender.cpp:56`. Empty-payload false still returns before any socket call. Do not flash.

**Dependencies:** Task 1

**Files likely touched:**

- `src/TcpFrameSender.cpp`

**Estimated scope:** XS (1 file)

## Task 3: Slide socket options after connect

**Description:** Close CC-1. Move `client_.setNoDelay(true)` and `client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000)` from `begin` to the success path of `ensureTcpConnected`, immediately after `connect` returns true. Run them on every successful connect. Leave `WiFi.mode`, `WiFi.setSleep(false)`, and `WiFi.persistent(false)` in `begin`. Ignore the two return values, as `begin` does today. Do not fail the link and do not log. Do not pass `SEND_TIMEOUT_MS` to `connect`. Then replace the comment at `include/AppConfig.h:188-193` so it says: options run only after a successful `connect`; `setTimeout` takes seconds on this core and is not the send deadline; `sendAll` checks `millis` around each non-blocking `send`; do not delete that test because `setTimeout` exists; `connect` keeps `TCP_CONNECT_TIMEOUT_MS`. Do not change `SEND_TIMEOUT_MS`, the `static_assert` at lines 196-198, or any other constant. Do not merge the two prefix writes. Behavior-preserving, no pin change, no wire change, no new dependency. The one runtime delta is that `TCP_NODELAY` and the seconds timeout now reach the descriptor that carries frames. Nagle-on was the bug, not a behavior to keep.

**Acceptance criteria:**

- [ ] `begin` does not call `setNoDelay` or `setTimeout`; both run only after `connect` returns true, on every successful connect
- [ ] `connect` is still called with `app_config::TCP_CONNECT_TIMEOUT_MS`; `SEND_TIMEOUT_MS` is still 10000; the whole-second assert is unchanged
- [ ] The comment at lines 188-193 no longer says `setTimeout` caps the send, and it names the `millis` test in `sendAll` as the deadline

**Verification:**

- [ ] Tests pass: `just test`
- [ ] Build succeeds: `just build`
- [ ] Manual check: read `begin`, `ensureTcpConnected`, and the comment. The Task 2 loop is still the deadline. No new type. Do not flash.

**Dependencies:** Task 2

**Files likely touched:**

- `src/TcpFrameSender.cpp`
- `include/AppConfig.h`

**Estimated scope:** S (2 files)

## Risks and Mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| A `size_t` store of `send`'s -1 advances `sent` by a huge count and corrupts the stream | High | Task 2 stores the return in a signed integer first. Stop if a 0 or a negative value can reach `sent +=`. |
| `send` on `fd()` skips `WiFiClient::write`'s internal `stop()` on a hard error | Med | Return false. Existing `sendFrame` calls `disconnect()`, which calls `client_.stop()`. Do not add a second close policy inside `sendAll`. |
| Task 2 is done and the old comment still says `setTimeout` caps the send | Med | The checkpoint after tasks 1-2 forbids stopping there. Task 3 rewrites the comment. Do not delete the `millis` test to make the old comment true. |
| CC-1 is treated as comment-only, so Nagle stays off the socket | Med | Task 3 stop condition is the two calls on the live socket, not the comment alone. Do not merge the prefix writes. |
| Installed `WiFiClient.cpp` is not core `3.20016.0` | Med | Re-read `setTimeout`, `setNoDelay`, `connect`, and `write` before editing. If `setsockopt` no longer requires a live `fd`, stop. Do not invent a second transport. |
| A fake `Client` or a new file sneaks in so the loop can be unit-tested | High | Task 1 forbids new test files. The skeptic forbids the port. `just test` only runs the three existing host tests. |
| Constant or pin edits ride along in `AppConfig.h` | High | Task 3 may change only the comment at lines 188-193. `CAMERA_FB_COUNT` stays 2. |

## Open Questions

- None block these three tasks. Dropped items stay dropped: `CAMERA_FB_COUNT` stays 2 (CR-1), `lastWake` stays as it is (CR-4), raw TCP stays (SEC-1), the camera caret stays (SEC-2), the README library count stays (CC-2).
- Device proof of `TCP_NODELAY` and of the send deadline needs a board and a receiver the operator owns. This plan does not include that run and does not tell the agent to flash.
- If `send` returning 0 on this core means "peer closed" rather than "no bytes", still do not advance `sent`. The deadline and the `connected()` test already end the loop. Do not disconnect on 0 inside `sendAll`.

## Parallelization

Do not parallelize. Task 2 and Task 3 share `src/TcpFrameSender.cpp`. One agent, in order.

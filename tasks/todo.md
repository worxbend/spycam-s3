# Todo: Sender deadline and socket options

Wording matches `tasks/plan.md`. Tick here. Do not add a task. Do not split a file. Do not flash.

Skeptic dropped the `AppConfig.h` split and the WiFi-station split. They are not tasks. `lib/` stays hardware-free. Framing calls stay `frame_protocol::`. `CameraFrame`, `CameraPins`, and `LatestFrameSlot` stay. `main.cpp` stays the composition root.

## Phase 1: Host pin

## Task 1: Pin host characterization

Behavior-preserving, no pin change, no wire change, no new dependency.

A socket characterization cannot exist off-device. `WiFiClient` is not in the native env (`platformio.ini` `test_build_src = false`). A fake `Client` is forbidden. The existing host tests are the pin for logic that already lives in `lib/`.

- [ ] `just test` passes on the untouched tree
- [ ] No file added or edited under `test/`, `lib/`, `include/`, or `src/`
- [ ] `lib/frame_protocol`, `lib/timing`, and `lib/log_level` headers still include only `stdint.h` or `stddef.h`
- [ ] Manual check: 20-byte test still expects magic `4A 50 47 44` and camera id after the 16-byte header

**Verification:** `just test`

**Dependencies:** None

**Files:** none

**Scope:** XS

## Phase 2: Send deadline

## Task 2: Bound each send attempt

Behavior-preserving, no pin change, no wire change, no new dependency.

One runtime delta: `sendAll` uses `send(client_.fd(), ..., MSG_DONTWAIT)` so the `millis` test can run between attempts. Store the return in a signed integer. Positive count advances `sent`. `EAGAIN` / `EWOULDBLOCK` wait 5 ms. Any other `errno` returns false. A 0 does not advance `sent`. Do not edit `AppConfig.h` here. Do not add a type.

- [ ] `sendAll` does not call `client_.write`
- [ ] A 0 or a negative `send` does not move `sent`
- [ ] Header, then camera id, then payload; `disconnect()` still runs when `sendAll` returns false
- [ ] `sequence_++` still happens once per attempt, before the writes
- [ ] Empty-payload false still does not disconnect

**Verification:** `just test`, then `just build`

**Dependencies:** Task 1

**Files:** `src/TcpFrameSender.cpp`

**Scope:** XS

## Checkpoint: After tasks 1-2

- [ ] `just test` passes
- [ ] `just build` passes
- [ ] `sendAll` no longer calls `client_.write`
- [ ] No new type and no new file
- [ ] `include/AppConfig.h:188-193` is still the old sentence
- [ ] Human review before Task 3

Do not stop the plan at this checkpoint. The comment is still false until Task 3.

## Phase 3: Socket options

## Task 3: Slide socket options after connect

Behavior-preserving, no pin change, no wire change, no new dependency.

One runtime delta: `setNoDelay(true)` and `setTimeout(SEND_TIMEOUT_MS / 1000)` run on the live socket after `connect` returns true. Nagle-on is the bug, not a behavior to keep. `connect` still takes `TCP_CONNECT_TIMEOUT_MS`. Comment at `include/AppConfig.h:188-193` only. No constant value changes.

- [ ] `begin` does not call `setNoDelay` or `setTimeout`
- [ ] Both calls run only after `connect` returns true, on every successful connect
- [ ] `WiFi.mode`, `setSleep(false)`, and `persistent(false)` stay in `begin`
- [ ] `SEND_TIMEOUT_MS` is still 10000 and the whole-second assert is unchanged
- [ ] The comment does not call `setTimeout` the send cap; it names the `millis` test in `sendAll`
- [ ] The two prefix writes are still two writes

**Verification:** `just test`, then `just build`

**Dependencies:** Task 2

**Files:** `src/TcpFrameSender.cpp`, `include/AppConfig.h`

**Scope:** S

## Checkpoint: After task 3

- [ ] `just test` passes
- [ ] `just build` passes
- [ ] `begin` does not call `setNoDelay` or `setTimeout`
- [ ] Both calls sit on the success path of `ensureTcpConnected`
- [ ] The comment matches that order
- [ ] The 20-byte prefix expectation is unchanged
- [ ] No new dependency, no pin change, no wire change
- [ ] Ready for review

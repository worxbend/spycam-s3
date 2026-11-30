# Review for the implementing agent

Skeptic file wins. `tasks/review-notes/10-skeptic.md` overrides every other note when they disagree. All ten notes were present. None were missing. This pass did not invent a finding for an empty section.

Do not edit `lib/` to satisfy a line count. Do not split a file. The work that remains is two edits inside the sender, plus one false comment.

## Scope and HEAD commit

Scope is the firmware tree reviewed in `tasks/review-notes/`, judged again against the files those notes cite. This document is the input for a later implementing agent. It is not that implementation.

HEAD is `main` at `71e0ef4b7c55a2313f596710e53d3f52ddec19cc`. That is the full id in `.git/refs/heads/main`. The reflog has one entry: the clone of `github.com:worxbend/spycam-s3.git` onto that commit. The notes call this baseline `71e0ef4`. This pass did not run `git status`, `just test`, or `just build`.

Files opened for the citations below:

- `include/AppConfig.h` (251 lines). The false send-cap sentence is lines 188-193. `SEND_TIMEOUT_MS` is 10000 at line 194. The whole-second assert is lines 196-198. `CAMERA_FB_COUNT` is 2 at line 136. The assert is `>= 2` at lines 137-139.
- `include/CameraFrame.h` (66 lines on disk). Notes 02 and 04 say 66. Notes 01, 05, 07, 08, and 09 say 65. The return call is line 59. The "blocks forever" sentence is line 13. No finding turns on that one-line count.
- `include/TcpFrameSender.h` (41 lines). One `WiFiClient` at line 35.
- `include/CameraPins.h`, `include/LatestFrameSlot.h`, `include/CameraManager.h`.
- `src/TcpFrameSender.cpp` (199 lines). `begin` calls `setNoDelay` and `setTimeout` at lines 29-30. `connect` is line 148. The `millis` test is line 170. `client_.write` is line 177.
- `src/main.cpp` (167 lines). `senderTask` calls `begin` at line 106, then `ensureConnected`, `takeLatest`, `sendFrame` at lines 110-123.
- `lib/frame_protocol/src/FrameProtocol.h`. Magic `0x4A504744`, header 16, camera id 4, lines 8-10.
- `test/test_frame_protocol/test_frame_protocol.cpp`. No resync on a bad magic, lines 20-22. The 20-byte prefix, lines 141-154.
- `platformio.ini`. Native env does not compile `src/` (`test_build_src = false`, line 33). Camera dep is `espressif/esp32-camera@^2.0.4` at line 29.
- `.gitignore` line 6 is `include/credentials.h`. That header was not opened.
- Installed Arduino-ESP32 core `framework-arduinoespressif32` `3.20016.0` (`package.json` version). `WiFiClient::setTimeout` is `WiFiClient.cpp:325`. `setNoDelay` is `WiFiClient.cpp:358`. `connect` assigns `_timeout` from its argument (`WiFiClient.cpp:222`), sets `SO_SNDTIMEO` from that timeval (`WiFiClient.cpp:240-241` and `:282`), leaves `TCP_NODELAY` commented out (`WiFiClient.cpp:286`), and clears `O_NONBLOCK` (`WiFiClient.cpp:289`). `fd()` is -1 while `clientSocketHandle` is null (`WiFiClient.cpp:611-614`). `write` is `WiFiClient.cpp:389-442`. Public `fd()` is `WiFiClient.h:87`.

`include/credentials.h` was not opened. `.pio` was not opened. No resolved `esp32-camera` version was read from a lockfile. There is no lockfile in the tree.

## Baseline to preserve

Commit `71e0ef4` is the library split that already exists. Preserve it.

- `lib/frame_protocol`, `lib/timing`, and `lib/log_level` stay freestanding. Each header includes only `stdint.h` or `stddef.h`. Each `library.json` says so and has `"dependencies": {}`. Do not put Arduino, FreeRTOS, or `esp_camera` into those headers. Do not fold `log_level` back into `src/SerialLog.cpp`. Do not add a fourth library.
- JPGD stays. Magic `0x4A504744`, 16-byte header, 4-byte camera id (`lib/frame_protocol/src/FrameProtocol.h:8-10`). The client writes header, then camera id, then JPEG (`src/TcpFrameSender.cpp:65-67`). The 20-byte concatenation stays pinned at `test/test_frame_protocol/test_frame_protocol.cpp:141-154`. Do not set `HEADER_SIZE` to 20. Do not merge the two writes.
- `CameraFrame` stays the only owner of `esp_camera_fb_return` (`include/CameraFrame.h:59`). No raw `camera_fb_t*` getter (`include/CameraFrame.h:16-18`). The sender borrows (`include/TcpFrameSender.h:20-23`, `src/TcpFrameSender.cpp:42`). `senderTask` drops the handle at the end of the iteration (`src/main.cpp:121-123`).
- `include/credentials.h` stays gitignored (`.gitignore:6`). `include/AppConfig.h:37-63` copies `WIFI_SSID` and `WIFI_PASSWORD`, then undefines the macros. Do not log the password. Do not commit the header. The only runtime use is `WiFi.begin` at `src/TcpFrameSender.cpp:119`.
- No UI. `README.md:47` is a long-lived raw TCP stream. No HTTP, websocket, JSON, delimiter, or text framing. No HTML, CSS, or JS file is in the tree.

Also leave these values alone. The skeptic dropped every proposal to change them.

- `CAMERA_FB_COUNT` stays 2. The assert stays `>= 2` (`include/AppConfig.h:136-139`). `CAMERA_FB_COUNT_NO_PSRAM` stays 1.
- Pin numbers stay in `include/CameraPins.h` only.
- `connect` keeps `TCP_CONNECT_TIMEOUT_MS` as its third argument (`src/TcpFrameSender.cpp:148`). Do not pass `SEND_TIMEOUT_MS` there.
- `WiFi.mode(WIFI_STA)`, `WiFi.setSleep(false)`, and `WiFi.persistent(false)` stay in `begin` (`src/TcpFrameSender.cpp:26-28`).
- `sequence_++` stays before the writes (`src/TcpFrameSender.cpp:56`). A failed send still consumes that sequence.
- A failed `sendAll` still `disconnect()`s inside `sendFrame` (`src/TcpFrameSender.cpp:70-74`). An empty payload returns false and does not disconnect (`src/TcpFrameSender.cpp:46-48`).
- `main.cpp` stays the composition root. Order stays connect, then take, then send (`src/main.cpp:110-123`).
- Framing calls stay `frame_protocol::buildHeader` and `frame_protocol::buildCameraId`.

## Context map that exists today

One deployable. One board. One binary. ESP32-S3 camera client, Arduino, GOOUUU pin map. Not a web monolith, not services. Runtime is the pipeline in `README.md:21-23`: camera task, one slot, TCP sender task. Transport is `README.md:47`.

The map records modules that exist. A class of subdomain is not a bounded context and does not authorize a split.

Built:

- Board pins. `camera_pins` in `include/CameraPins.h`. GPIO constants only.
- Wire. `frame_protocol` in `lib/frame_protocol/src/FrameProtocol.h`. Terms: `MAGIC_JPGD`, `HEADER_SIZE` 16, `CAMERA_ID_SIZE` 4, sequence, payload length, timestamp, camera id. Big-endian. The 20-byte prefix is the 16 then the 4. Two writes (`README.md:65`, `src/TcpFrameSender.cpp:65-67`).
- Diagnostics, one language, two units. `serial_log::Level` and `levelEnabled` in `lib/log_level/src/LogLevel.h`. Print, truncation, and baud in `src/SerialLog.cpp`. Shared kernel: small, explicit, one owner. The host test includes only `LogLevel.h`.
- Timing. `timing::IntervalTimer` and `timing::Backoff` in `lib/timing/src/Timing.h`. Callers pass milliseconds. Not a domain context.
- Latest-frame policy. `LatestFrameSlot`. One frame, drop the unread one, never a queue (`include/LatestFrameSlot.h:15-16`). It moves `CameraFrame`. It is a module, not a second bounded context.
- Link. `TcpFrameSender`. WiFi and TCP are one language. `ensureConnected` is WiFi then TCP (`src/TcpFrameSender.cpp:34-39`).
- Composition. `setup`, `cameraTask`, and `senderTask` in `src/main.cpp`. One script.
- Capture. Not a sealed context. `camera_manager`, `CameraFrame`, the camera task, and the sensor constants share one pipeline language, spread across files, with no translation boundary.

Not a context:

- `include/AppConfig.h`. Unsplit constants for one binary. Site strings, sensor knobs, log level, task stack, priority, and core. Not a shared kernel.
- The external receiver. `platformio.ini:3` names `../spycam`. Not opened. No partnership is drawn.
- Bluetooth. Named on the board profile only (`boards/goouuu_esp32_s3_cam.json:30-33`). No firmware file starts it.
- Clean rings, ports, CQRS, event sourcing, a repository, an aggregate, domain events. Not built.

Relationships that exist:

- `camera_manager` copies pin constants into one `camera_config_t` (`src/CameraManager.cpp:14-29`). It does not rename them.
- `TcpFrameSender` calls `buildHeader` and `buildCameraId` and writes those bytes (`src/TcpFrameSender.cpp:58-67`). It has no second word for magic, sequence, length, or timestamp. The sender picks the write boundaries. That is not an anti-corruption layer.
- `SerialLog` shares the kernel with `log_level`.
- `LatestFrameSlot` and the sender use `CameraFrame` by move or by const reference. Same type. The sender includes `CameraFrame.h`, which includes `esp_camera.h`. That is the pipeline.
- `main` wires one binary. One side. Not a partnership.

`README.md:41` says "The two directories under `lib/`". The tree has three. The map follows the three headers. The sentence is stale. The skeptic dropped the README edit. Do not delete `log_level` to make the sentence true. Do not edit the README in this plan.

## Target map

The only target map anyone proposed is an extract of files that are already mixed. The skeptic's largest justified split is none. That map is not a build target.

Rejected extract, named so it is not rebuilt:

| Wished cut | Mixed file it would extract | Why it stays mixed |
| --- | --- | --- |
| Capture constants, link constants, task constants | `include/AppConfig.h` | One operating point. `FRAME_INTERVAL_MS` is both the capture pace (`src/main.cpp:99`) and the slow-send compare (`src/TcpFrameSender.cpp:94`). `CAMERA_FB_COUNT` is tied to the buffer the sender holds (`include/AppConfig.h:129-133`). Task priorities are one assert (`include/AppConfig.h:239-241`). |
| `WifiStation` | `src/TcpFrameSender.cpp:110-138` | `ensureWifiConnected` calls `disconnect()` at line 116. One `backoff_` resets on WiFi success (line 136), TCP success (line 156), and a full send (line 78). |
| JPGD writer or send port | `src/TcpFrameSender.cpp:56-67` and `:160-187` | Bytes already have an owner, `frame_protocol`. A port would have one `WiFiClient` (`include/TcpFrameSender.h:35`). |
| Capture-task file, sender-task file | `src/main.cpp` | Both tasks close over `latestFrame` and `sender` (lines 16-17). A second file is a second composition root. |
| Queue, semaphore port, listener | `LatestFrameSlot` | One slot. Stale frame returns outside the mutex (`src/LatestFrameSlot.cpp:26-36`). |
| Portable buffer plus `esp_camera` adapter | `CameraFrame` | A second type is a second owner or a copy. |
| `features/`, `routes/`, page, dashboard | none | No UI exists. The product is the TCP client. |

Revisit a split only when a second transport must send the same JPEG, or a second board has a different pin map and different stream settings, and that code is in this repo. It is not.

## Skill-by-skill verdict

| Skill | Verdict |
| --- | --- |
| `clean-code-guard` | Applies as review only. No finding. SRP here is one actor, not a 200-line cap. `AppConfig.h` is one tune procedure. No move. |
| `code-complete` | Applies. Kept CC-1 (slide the two socket calls). Dropped CC-2 (README library count). Non-finding 5, which refused to replace `write`, loses to the skeptic on CR-2. |
| `code-perfection` and `refactoring-guru` | Apply as diagnose-and-stop. Both hints of divergent change are real. Both fail the cost test. No smell move. |
| `code-review` and `code-review-and-quality` | Apply as an evidence pass, not as a PR vote. Kept CR-2. Dropped CR-1, CR-4. CR-3 is the same slide as CC-1 and is not a second task. |
| `performance-engineering` | Applies only as a capacity reading of this one board. Does not apply as k6, Locust, py-spy, pprof, clinic.js, or a CI load gate. No `.github`. No measured stall. No change to `TARGET_FPS`, frame size, quality, `fb_count`, or chunk size from that note. |
| `performance-optimization` | Does not apply. No device timings. Do not add a bench harness. |
| `security-and-hardening` | Applies as the trust-boundary pass. Both of its findings were dropped. Password is not logged. Do not add bcrypt, HTTP, cookies, SQL, or XSS. |
| `security-best-practices` | Does not apply as a language pack. Its packs are Python, JavaScript, and Go. No Arduino pack. |
| `embedded-device-protocols`, `camera-and-wire`, `board-contracts` | Apply. JPGD stays 20 bytes. Pins stay in `CameraPins.h`. Native tests stay off `src/`. |
| `compatibility-ports` | Applies only as that stop rule. This is not a port. |
| `cpp-obs-plugin-development` | Does not apply. No libobs, no Qt, no OBS frontend, no CMake plugin target. Do not import OBS lifetimes. |
| `lua-c-integration` | Does not apply. No Lua. |
| `nim-c-interop`, `nim-memory-management` | Do not apply. No Nim. |
| `zig-build-and-memory` | Does not apply. No Zig. |
| `architecture`, `architecture-patterns`, `strategic-ddd` | Apply to the decision, not to an edit. Modular firmware. Transaction script in `main.cpp`. Not Clean Architecture, not hexagonal ports, not tactical DDD, not CQRS, not event sourcing. |
| `architecture-review` (Ontoly) | Does not apply. Not runnable. No `.ontoly/SoftwareGraph.json`. No repo match for `ontoly`. Do not invent node ids. |
| `frontend-ui-engineering`, `frontend-design`, `frontend-dev-guidelines` | Do not apply. No page, no component, no `package.json`, no MUI, no TanStack. Do not split a file because it is over 200 lines. |
| Voice skills (`i-have-adhd`, `caveman`, `ponytail`) | Shape the writeup. They do not authorize a split, a UI, or a new type. |

## Findings the skeptic kept

Ordered by leverage. CR-2 can hold a `CameraFrame` until a peer stops accepting, and it can repeat bytes on a stream that does not resync. CC-1 does not close that hole. CC-1 is still required: the option calls never reach the descriptor, and the comment invites a later edit to delete the only deadline.

### 1. CR-2

- file:line: `src/TcpFrameSender.cpp:177` (the `millis` test that does not wrap that call is line 170).
- smell: Timeout checked beside the blocking call, not around it. McConnell barricade on the wrong side of `write`.
- evidence: `sendAll` calls `client_.write` for up to 4096 bytes while `senderTask` still owns the `CameraFrame` (`src/main.cpp:121-123`). Installed `WiFiClient::write` (`WiFiClient.cpp:401-425`) waits in `select` for `WIFI_CLIENT_SELECT_TIMEOUT_US` (1000000, `WiFiClient.cpp:28`). Any `send` that returns greater than 0 sets `retry` back to `WIFI_CLIENT_MAX_WRITE_RETRY` (10, `WiFiClient.cpp:27` and `:425`). A peer that keeps accepting bytes never lets `write` return, so the `millis` test does not run. `include/AppConfig.h:129-133` says the held buffer is why `CAMERA_FB_COUNT` is 2. A `write` that does not return uses up that overlap. Second cost, same call: `select` less than 0 returns 0 and drops `totalBytesSent` (`WiFiClient.cpp:411-412`). `sendAll` treats 0 as no progress and writes the same offset again (`src/TcpFrameSender.cpp:178-180`). The receiver does not resync on a bad magic (`test/test_frame_protocol/test_frame_protocol.cpp:20-22`). `write` does not read `SO_SNDTIMEO`. Sliding `setTimeout` onto a live socket does not close this hole.
- treatment: Inside `sendAll` only. One non-blocking `send(client_.fd(), ..., MSG_DONTWAIT)` per loop pass. Store the return in a signed integer before any conversion to `size_t`. Advance `sent` only by a positive count. On `EAGAIN` or `EWOULDBLOCK`, keep the 5 ms delay and return to the `millis` test. On any other negative `errno`, return false and do not retry that offset. A 0 return does not advance `sent`; wait 5 ms and re-check the deadline, which is what a zero `write` does today. Keep the `connected()` test and `kSendChunkSize` 4096. Do not call `client_.stop()` inside `sendAll`. `sendFrame` already `disconnect()`s on false. Do not add a `Client` port, a base class, or a virtual writer. `WiFiClient.h:87` already exposes `fd()`. Declarations come from the headers the installed `WiFiClient.cpp` uses (`lwip/sockets.h`, `errno.h`) if they are not already visible. That is not a new PlatformIO dependency.
- conflict the skeptic settled: `02-code-complete.md` non-finding 5 says do not replace `WiFiClient::write` with `send`, because a 0 and a dropped partial cannot be told apart and failing every 0 would change the steady-state retry. The skeptic kept CR-2 anyway and wrote that CC-1 does not close the hole. The replacement stays. It does not fail every 0. It fails a hard `errno`, and it retries `EAGAIN` without moving `sent`.
- behavior that must not change: Header, then camera id, then payload. Magic, widths, and big-endian layout. Failure still `disconnect()`s before the next header. Sequence still increments once per attempt, before the writes, including a failed attempt. The frame is still released by the `CameraFrame` destructor, not by `sendAll`. Empty-payload false still does not disconnect. `kSendChunkSize` stays 4096. No pin change. No new file.
- test to add first: None. A host test cannot construct `WiFiClient`. `platformio.ini:33` does not compile `src/` into the native env. A fake client is the one-implementation port the skeptic forbade. The pin that already exists is `test/test_frame_protocol/test_frame_protocol.cpp:141-154`. Run `just test` before the edit. Do not add a test file.
- stop condition: A peer that accepts at least one byte whenever `send` is called cannot keep `sendAll` inside that call once `millis() - startedAt` passes `SEND_TIMEOUT_MS`. A 0 or a negative `send` does not move `sent`. No new type. `client_.write` is gone from `sendAll`. The 20-byte expectation is unchanged.

### 2. CC-1

- file:line: `src/TcpFrameSender.cpp:29`. The connect that overwrites the timeout is line 148. The comment that lies is `include/AppConfig.h:188-193`.
- smell: McConnell barricade on the wrong side of the boundary. The external call's failure is ignored. Fowler name for the edit: Slide Statements. CR-3 in `04-code-review.md` is this same pair of calls. Do not schedule it twice.
- evidence: `begin` runs `client_.setNoDelay(true)` and `client_.setTimeout(SEND_TIMEOUT_MS / 1000)` at lines 29-30. `senderTask` runs `begin` at `src/main.cpp:106`, before `connect` at line 148. `setNoDelay` (`WiFiClient.cpp:358-361`) calls `setsockopt` on `fd()` and stores nothing. `fd()` is -1 until `connect` assigns the handle. `setTimeout` (`WiFiClient.cpp:325-340`) calls `setsockopt` only when `fd() >= 0`; otherwise it returns 0, and `begin` ignores that return. The three-argument `connect` then sets `_timeout` from `TCP_CONNECT_TIMEOUT_MS` (8000, `include/AppConfig.h:186`), not from `SEND_TIMEOUT_MS`, and sets `SO_SNDTIMEO` from that timeval. `TCP_NODELAY` inside `connect` is commented out (`WiFiClient.cpp:286`). Each reconnect builds a new socket. `include/AppConfig.h:188-193` says the `setTimeout` call caps a frame send. It never configures the socket that carries frames. Nagle stays on for the 16-byte header and the 4-byte camera id. The comment invites a later edit to delete the `millis` test. `write` does not read `SO_SNDTIMEO`.
- treatment: Move both calls from `begin` to immediately after `connect` returns true inside `ensureTcpConnected`. Run them on every successful connect. The descriptor is new each time. Leave them out of `begin`. Ignore their return, as `begin` does today. Do not fail the link on a nonzero return. Do not log. No new type. Then replace the comment at `include/AppConfig.h:188-193` so it matches the code after both kept fixes: options run only after `connect` returns true; `setTimeout` takes seconds and is not the send deadline; `sendAll` checks `millis` around each non-blocking `send`; `connect` still receives `TCP_CONNECT_TIMEOUT_MS`. Do not change `SEND_TIMEOUT_MS`, the whole-second `static_assert`, or any other constant.
- behavior that must not change: `WiFi.mode`, `setSleep(false)`, and `persistent(false)` stay in `begin`. `connect` is still called with `TCP_CONNECT_TIMEOUT_MS`. Do not pass `SEND_TIMEOUT_MS` as the connect timeout. The `millis` deadline stays, in the form CR-2 left it. JPGD prefix, `CameraFrame` ownership, pins, and backoff stay. Constant numeric values stay. The whole-second assert stays, because `setTimeout` still takes seconds once it runs on a live socket.
- intended delta, not a regression: After the slide, `TCP_NODELAY` is actually set on the frame socket. Accidental Nagle-on is not a behavior to preserve. The call is already in the file. Do not treat the slide as comment-only. Do not merge the two prefix writes to "use" `TCP_NODELAY`.
- test to add first: None. Same reason as CR-2. No host test can construct `WiFiClient`. Do not add `getNoDelay` to a native test. The three sites the move must not blur, checked by reading the file: `begin` is the only caller of `setNoDelay` and `setTimeout` today; `connect` is called with `TCP_CONNECT_TIMEOUT_MS`; `sendAll` compares against `SEND_TIMEOUT_MS`. After the slide, the last two stay. `just test` stays green. `just build` must compile the firmware edit.
- stop condition: Those two calls run only after `connect` has returned true. `begin` no longer calls them. The `AppConfig.h` comment matches that order and does not call `setTimeout` the send cap. Stop earlier if the edit adds a type, a mock `Client`, a second `send` loop outside `sendAll`, or a change to the 20-byte prefix.

## Findings dropped, and why

The skeptic dropped these. Do not put them back.

| Id | Where it was filed | Why it is dropped |
| --- | --- | --- |
| CC-2 | `README.md:41` (note 02 also cites line 34) | The tree has three libraries. Each `library.json` already states the freestanding rule, and `LogLevel.h:19-22` states it again. A wrong count does not drop `just test` and does not put Arduino into a header. Not a present defect. |
| CR-1 | `include/AppConfig.h:136` | The proposed fix changes `CAMERA_FB_COUNT` from 2 to 3 and the assert from `>= 2` to `>= 3`. This review does not move the `fb_count` minimum. The DMA-queue claim cites `cam_hal.c` tags that are not in this tree and were not opened. The installed header that was opened says `CAMERA_GRAB_LATEST` keeps the last `fb_count` frames (`esp_camera.h:90`). That matches `include/AppConfig.h:129-133`. It does not show a third holder. `esp_camera.h:206-210` also does not say `esp_camera_fb_get` blocks forever, so the comment edit at `include/CameraFrame.h:13` is not established either. |
| CR-3 | `src/TcpFrameSender.cpp:29-30` | Same two calls as CC-1, and the same missing `fd` until `connect` returns. Not a second cost. Kept once under CC-1. |
| CR-4 | `src/main.cpp:99` | `vTaskDelayUntil` is the periodic timer `include/AppConfig.h:228-229` asks for. The task is not delayed when the wake time is already past, and the failure path resets `lastWake` only after `kCaptureRetryDelayMs` (`src/main.cpp:83-84`). Resetting it on a late success would drop the fixed period. No burst length was measured. `tasks.c` was not opened. |
| SEC-1 | `src/TcpFrameSender.cpp:148` | Outbound connect is the protocol. `README.md:47` requires raw TCP and forbids HTTP. Cleartext JPEG on that socket is the written transport. TLS, HTTP, or a second service would be a new protocol. |
| SEC-2 | `platformio.ini:29` | The caret can select a later 2.x. No lockfile is in the tree, `.pio` was not opened, and no resolved camera version was read. A pin with no version to write is not a present failure. `platformio.ini:6` already pins the platform exactly. That does not create a camera defect in the sources. |

Notes 01, 03, 05, 07, 08, and 09 filed no findings. Their non-findings are rejected splits. They are listed under "What must not be built". Do not promote a non-finding into a task.

## Target tree after all accepted splits

Accepted splits: none. The tree after the work is the tree that exists. Two files change in place. No file is added or renamed.

```text
include/AppConfig.h                  one board's operating point; comment at 188-193 only
include/CameraFrame.h                sole esp_camera_fb_return owner
include/CameraManager.h             begin and capture for the one sensor
include/CameraPins.h                 vendor GPIO map, the only pin numbers
include/LatestFrameSlot.h            one frame, drop stale, never a queue
include/SerialLog.h                  printf wrappers over the level predicate
include/TcpFrameSender.h             one sender type; do not add a port
include/README                       PlatformIO template, not a model
src/CameraManager.cpp                fill one camera_config_t; return one CameraFrame
src/LatestFrameSlot.cpp              swap under the mutex; return the stale frame outside it
src/SerialLog.cpp                    UART print, truncation, and baud
src/TcpFrameSender.cpp               keep the link and push one frame; both edits land here
src/main.cpp                         composition root; connect, then take, then send
lib/frame_protocol/library.json      freestanding rule for the wire library
lib/frame_protocol/src/FrameProtocol.h
                                     JPGD bytes; callers stay frame_protocol::
lib/log_level/library.json           freestanding rule for the level predicate
lib/log_level/src/LogLevel.h         levelEnabled without Serial or millis
lib/timing/library.json              freestanding rule for interval and backoff
lib/timing/src/Timing.h              IntervalTimer and Backoff
lib/README                           PlatformIO template, not a model
test/test_frame_protocol/test_frame_protocol.cpp
                                     host pin for the 20-byte prefix
test/test_log_level/test_log_level.cpp
                                     host pin for the 4x4 level table
test/test_timing/test_timing.cpp     host pin for wrap and backoff saturation
test/README                          PlatformIO scaffold, not missing tests
platformio.ini                       firmware env plus native env; native does not compile src/
justfile                             just test and just build; do not flash from this plan
README.md                            operator text; leave the stale library count
boards/goouuu_esp32_s3_cam.json      board definition, not a second pin map
.gitignore                           credentials.h stays ignored
```

One reason to change, per file, is the clause after the path. `src/TcpFrameSender.cpp` is the only body that changes. `include/AppConfig.h` changes only in the comment at lines 188-193. Every other file's reason is why it stays.

## What must not be built

- A split of `include/AppConfig.h`, `src/TcpFrameSender.cpp`, `src/main.cpp`, or `src/CameraManager.cpp`.
- A `WifiStation` type, a JPGD writer type, a sender-stats type, or a `Client` / write-function port.
- A move of `cameraTask` or `senderTask` out of `main.cpp`. A task-spec parameter object.
- A move of `CameraFrame`, `CameraPins`, or `LatestFrameSlot`. A queue in place of the slot. A raw-pointer escape. A second `esp_camera_fb_return`.
- A change to pin numbers, `CAMERA_FB_COUNT`, `HEADER_SIZE`, magic, field order, or the two prefix writes.
- A host test that includes `AppConfig.h`, links `WiFiClient`, or fakes a socket.
- A new dependency in `platformio.ini` or any `library.json`. Hardware includes in `lib/`.
- An edit to `README.md`, including the "two directories" sentence. The skeptic dropped CC-2.
- TLS, HTTP, a websocket, a captive portal, a browser viewer, a cookie, SQL, an XSS filter, bcrypt of the WiFi password, bluetooth, a second service.
- A page, a dashboard, a component, Storybook, design tokens, `features/`, `routes/`, MUI, or TanStack.
- Clean Architecture rings, hexagonal ports, CQRS, event sourcing, a repository, an aggregate, or domain events.
- k6, Locust, py-spy, pprof, a metrics task, a per-chunk heap read, or a load aimed at `SERVER_HOST`.
- A flash, a serial bench, or a resize of task stacks from `stack_free`. This plan does not tell the agent to flash.
- An exact pin of `esp32-camera` invented without a resolved version a human read. SEC-2 stays dropped.
- A reset of `lastWake` on a late successful capture. CR-4 stays dropped.
- Deleting the `millis` deadline because `setTimeout` "already handles it".

Skipped by this review pass: `git status`, `just test`, `just build`, flash, `include/credentials.h`, `.pio`, and the esp32-camera driver sources. Risk: the working tree may differ from `71e0ef4` by uncommitted edits this pass did not list. Risk: a later PlatformIO resolve can fetch a different `WiFiClient.cpp` than `3.20016.0`. Re-read `setTimeout`, `setNoDelay`, `connect`, and `write` before editing if the installed version is not that one.

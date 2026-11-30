Next action: do not split this firmware. This note is the review. No source file was edited.

# Files opened

Line counts are the last line read. The seven counts given at review start all match: `include/AppConfig.h` 251, `src/TcpFrameSender.cpp` 199, `src/main.cpp` 167, `test/test_frame_protocol/test_frame_protocol.cpp` 172, `src/SerialLog.cpp` 104, `src/CameraManager.cpp` 96, `src/LatestFrameSlot.cpp` 73.

Firmware and project files:

- `include/AppConfig.h` (251)
- `include/CameraFrame.h` (65)
- `include/CameraManager.h` (13)
- `include/CameraPins.h` (24)
- `include/LatestFrameSlot.h` (25)
- `include/SerialLog.h` (17)
- `include/TcpFrameSender.h` (41)
- `include/README` (39)
- `src/CameraManager.cpp` (96)
- `src/LatestFrameSlot.cpp` (73)
- `src/SerialLog.cpp` (104)
- `src/TcpFrameSender.cpp` (199)
- `src/main.cpp` (167)
- `lib/frame_protocol/src/FrameProtocol.h` (33)
- `lib/frame_protocol/library.json` (13)
- `lib/log_level/src/LogLevel.h` (28)
- `lib/log_level/library.json` (13)
- `lib/timing/src/Timing.h` (49)
- `lib/timing/library.json` (13)
- `lib/README` (46)
- `test/test_frame_protocol/test_frame_protocol.cpp` (172)
- `test/test_log_level/test_log_level.cpp` (68)
- `test/test_timing/test_timing.cpp` (98)
- `test/README` (11)
- `platformio.ini` (36)
- `justfile` (76)
- `README.md` (100)
- `boards/goouuu_esp32_s3_cam.json` (55)
- `.gitignore` (6)
- `tasks/review-notes/09-frontend.md` (lines 1-80 only)

Skills:

- `/home/worxbend/.agents/skills/architecture/SKILL.md`
- `/home/worxbend/.agents/skills/architecture/context-discovery.md`
- `/home/worxbend/.agents/skills/architecture/trade-off-analysis.md`
- `/home/worxbend/.agents/skills/architecture/pattern-selection.md`
- `/home/worxbend/.agents/skills/architecture/patterns-reference.md`
- `/home/worxbend/.agents/skills/architecture-patterns/SKILL.md`
- `/home/worxbend/.agents/skills/strategic-ddd/SKILL.md`
- `/home/worxbend/.agents/skills/strategic-ddd/references/rules.md`
- `/home/worxbend/.agents/skills/strategic-ddd/references/sources.md`
- `/home/worxbend/.agents/skills/architecture-review/SKILL.md`
- `/home/worxbend/.agents/skills/architecture-review/reference/fallbacks.md`
- `/home/worxbend/.grok/rules/voice.md`
- `/home/worxbend/.agents/skills/i-have-adhd/SKILL.md`
- `/home/worxbend/.agents/skills/caveman/SKILL.md`
- `/home/worxbend/.agents/skills/ponytail/SKILL.md` (through line 60)

Not opened: `include/credentials.h`. `.gitignore:6` ignores it. `include/AppConfig.h:7-9` includes it only when the header is present. `include/AppConfig.h:37-63` copies `WIFI_SSID` and `WIFI_PASSWORD`, then undefines those macros. `.pio` was not opened. `../spycam` was not opened. `platformio.ini:3` only names it.

Search, not a file open: repo text search for `ontoly` found no match. `.ontoly/` is not in the tree. A content search for `bluetooth`, `WiFiClient`, `UDP`, `HTTPClient`, `WebServer`, `repository`, `domain event`, and `aggregate` found `boards/goouuu_esp32_s3_cam.json:32` (`bluetooth` inside the board connectivity list), `include/TcpFrameSender.h:5` and `:35` (`WiFiClient`), and the `WiFiClient::setTimeout` comments at `include/AppConfig.h:191-197`. No second socket type.

# Skill verdict (applies or does not, and why)

`architecture` applies. This is a shape choice for one firmware that already runs. The matrix in `context-discovery.md` puts a solo, one-device program on the simple side, not the enterprise side. There is one firmware environment, `platformio.ini:5-8`, and one maintainer in the attribute list below. The decision tree in `pattern-selection.md` stops at a transaction script: no database, few rules, no independent scaling, no bus. The 3 questions in that file (what problem, what simpler option, can it wait) are how the options below were judged.

`architecture-patterns` applies as the reject table, not as a target. Domain complexity is a handful of pipeline invariants, not entities with rules that span a model. Lifetime is long enough to keep the current module cuts. Integration variance is one camera driver, one WiFi stack, and one `WiFiClient`. Team size is one. Host tests already cover the pure parts. Clean Architecture, hexagonal ports, tactical DDD, CQRS, and event sourcing do not meet the "use when" column. Transaction script is the row that matches `src/main.cpp`.

`strategic-ddd` applies to the map, and to no edit. Subdomain class is not a bounded context and does not authorize a split (`references/rules.md`, and the subdomain-versus-context winner in `references/sources.md`). The map records modules that exist. A wished split is marked not built (map-versus-wish winner in that same file). No original Evans or Fowler page was read, so this note cites no page. Shared kernel is allowed only when small, explicit, and one owner can change it; that test is used below. Tactical DDD stays with `architecture-patterns` and was not applied.

`architecture-review` does not apply. Not runnable. No `.ontoly/SoftwareGraph.json`. No repo config. No graph was built. No node id is used. `command -v ontoly` was not executed: this worker has no shell. Absence of the config is the check that was possible.

# Classification

One deployable. One board. One binary. ESP32-S3 camera client, Arduino framework, GOOUUU pin map.

Not a web monolith, not a modular monolith of services, not microservices. `README.md:21-23` is the whole runtime: camera task, then one slot, then TCP sender task. `README.md:47` is the whole transport: a long-lived raw TCP stream, no HTTP, no websocket, no JSON.

Closest cell in the architecture matrix: solo and simple. The difference from a CRUD MVP is hardware. The rules that matter are frame freshness, a camera that must not wedge, and reconnect. They are already procedural. They are not a domain model.

Data access: none. `camera_manager::capture` returns `CameraFrame(esp_camera_fb_get())` at `src/CameraManager.cpp:91-94`. Return to the driver is `include/CameraFrame.h:56-61`. A repository would wrap one driver that this program does not swap.

Pattern name for the loops: transaction script. `cameraTask` and `senderTask` in `src/main.cpp` are the scripts. `LatestFrameSlot` is the one policy object. It is not an aggregate. Nothing is event-sourced.

# Quality attributes

Rank, written down, best first:

1. Frame freshness. The slot holds one frame and drops the older one.
2. No wedged camera. Every `camera_fb_t` goes back through `CameraFrame`. The driver has a second buffer while a frame sits in the slot or the sender.
3. Reconnect. WiFi and TCP come back with backoff. The sender does not keep a frame across that wait.
4. Host-testable protocol. `lib/frame_protocol`, `lib/timing`, and `lib/log_level` stay free of Arduino, FreeRTOS, and `esp_camera`.
5. Small firmware. One board, few files, no extra type.
6. One maintainer. One config surface, one flash image.

A split that does not help 1-4, and that hurts 5 or 6, loses.

# Options

Option A, the simplest. Keep this modular firmware. Extract a file only when it has two unrelated reasons to change and the cut does not pull apart an invariant that already crosses that cut. Applying that rule to the files opened: the extract set is empty. Detail is under Non-findings.

Option B. Cut the tree now into the suggested names: board pins, capture, latest-frame policy, link (wifi and tcp), wire (JPGD), diagnostics, composition root. Translate at every edge. Do not share `CameraFrame`.

Option C. Clean Architecture rings, hexagonal ports, CQRS, event sourcing, or a second service. Compared so the reject is on the code, not on taste.

Option A against the rank. Freshness, wedge, reconnect, and the host tests stay as they are. File count stays. One person still edits `include/AppConfig.h` for one board. No new mapping code.

Option B against the rank. Freshness gets no new behavior. The wedge gets a new place to leak a buffer: a translated frame type, or a task file that can call `takeLatest` before `ensureConnected`. Reconnect gets no new behavior. The protocol is already host-tested; moving `CAMERA_ID` into `lib/frame_protocol` would put a device identity into the wire layout. File count goes up. One maintainer hunts. The names are useful as words for mixes. They are not a map of boundaries that exist. Filing them as contexts would be the wish, not the system.

Option C against the rank. There is no second delivery channel. The only client type is `WiFiClient` at `include/TcpFrameSender.h:35`. `boards/goouuu_esp32_s3_cam.json:30-33` lists wifi and bluetooth as chip connectivity. No firmware file includes bluetooth. A port of "send bytes" would have one adapter. CQRS needs a read model that is not the write model. There is no stored write model. One slot. `include/LatestFrameSlot.h:15-16` says the slot holds the newest frame and never a queue. An event log would keep stale frames, which fights freshness. Microservices need more than one team and more than one scaling limit. This is one binary. `pattern-selection.md` says those patterns are red flags here. The simpler option is A.

Decision. Option A. No extract in this review.

Trade accepted. `include/AppConfig.h` still mixes site strings, sensor knobs, log level, and task placement. One maintainer pays that by reading one header. That is cheaper than a second header that cannot be flashed alone.

Revisit when this repo gains a second transport that sends the same JPEG, or a second board whose pin map and stream settings actually differ. Until that code exists, do not add the split.

# Context map

The map is the modules that exist. Class does not create a context.

Subdomain class:

- Core: drop the stale frame, and return every camera buffer. `LatestFrameSlot`, `CameraFrame`, `CAMERA_FB_COUNT >= 2`, and take-after-connect.
- Supporting: sensor bring-up (`camera_manager`). WiFi-then-TCP reconnect (`TcpFrameSender`).
- Generic: JPGD bytes, interval and backoff arithmetic, log-level predicate, the vendor GPIO list, UART print.

Built, and the language already in the file:

- Board pins. Built. `camera_pins` in `include/CameraPins.h`. GPIO constants only. That file does not mix another language.
- Wire. Built. `frame_protocol` in `lib/frame_protocol/src/FrameProtocol.h`. Terms in code: `MAGIC_JPGD` `0x4A504744`, `HEADER_SIZE` 16, `CAMERA_ID_SIZE` 4, sequence, payload length, timestamp, camera id. Big-endian. The 20-byte prefix is those 16 bytes then those 4 bytes. `README.md:65` says the client sends them as two writes. Do not change that prefix.
- Diagnostics language, one language, two units. `serial_log::Level` and `levelEnabled` in `lib/log_level/src/LogLevel.h`. Serial print, truncation, and baud live in `src/SerialLog.cpp`. Same namespace. This is the shared kernel: small, explicit, one owner. `test/test_log_level/test_log_level.cpp` includes only `LogLevel.h`.
- Timing. Built as a generic module, not a domain context. `timing::IntervalTimer` and `timing::Backoff` in `lib/timing/src/Timing.h`. Callers pass milliseconds. No Arduino include. `lib/timing/library.json:4` states that limit. Same sentence in the other two `library.json` files.
- Latest-frame policy. Built as one class. Terms: put, take, stale, drop, newest, never a queue. It is a module. It is not a second bounded context. It moves `CameraFrame`. A copy at that edge would be a second buffer.
- Link. Built as `TcpFrameSender`. WiFi and TCP are one language here. `src/TcpFrameSender.cpp:34-39` is `ensureWifiConnected` then `ensureTcpConnected`. Not two contexts.
- Composition. Built as `setup`, `cameraTask`, and `senderTask` in `src/main.cpp`. One script. Not its own context.
- Capture. Not a sealed context. `camera_manager`, `CameraFrame`, the camera task, and the sensor constants in `AppConfig.h` share one pipeline language: frame, buffer, framesize, JPEG quality, rotation, PSRAM. Spread across files. No translation boundary.

Not a context:

- `include/AppConfig.h`. Unsplit constants for one binary. It names capture knobs, link endpoints, `CAMERA_ID`, log level, and task stack, priority, and core. It is not a shared kernel. It is not small, and it mixes those languages. One owner is not enough to call it a kernel.
- External receiver. Not in this tree. `platformio.ini:3` points at `../spycam`. Not opened. No partnership is drawn.
- Bluetooth. Not built. Separate ways. Do not wire it.
- Clean rings, ports, CQRS, event sourcing, a repository, an aggregate, domain events. Not built.

Relationships that exist:

- `camera_manager` is a conformist to `camera_pins`. `src/CameraManager.cpp:14-29` copies the pin constants into one `camera_config_t`. It does not rename them.
- `TcpFrameSender` is a conformist to `frame_protocol`. `src/TcpFrameSender.cpp:58-67` calls `buildHeader` and `buildCameraId` and writes those bytes, then the JPEG. The sender has no second word for magic, sequence, length, or timestamp. The gray part not drawn as a second relationship: the sender picks the write boundaries (two writes, then the payload). The part this note protects is the byte layout. An anti-corruption layer is the wrong name. There is no foreign model being translated.
- `SerialLog` shares the kernel above with `log_level`. Not a second language. Not an anti-corruption layer.
- `LatestFrameSlot` and the sender take `CameraFrame` by move or by const reference. Same type. Refused: a published byte-span that would let the link forget `CameraFrame`. `include/TcpFrameSender.h:8` includes `CameraFrame.h`, and `include/CameraFrame.h:6` includes `esp_camera.h`. The sender sees the camera header because it borrows the buffer. That is the pipeline, not an accident of `AppConfig.h`.
- `main` wires the pieces. One owner. One binary. Not a partnership. Partnership needs two sides that fail delivery together and plan the interface. Here there is one side.

`README.md:34-36` lists `frame_protocol` and `timing`. `README.md:41` says "The two directories under `lib/`". The tree has three: `lib/frame_protocol`, `lib/timing`, `lib/log_level`. The map follows the three headers and the three `library.json` files. The README sentence is stale. That is not a firmware split. Do not delete `log_level` to make the sentence true.

`include/README`, `lib/README`, and `test/README` are PlatformIO template text. They are not a model.

# Findings

None. The extract set from Option A is empty. Empty only after the file list above, and after the rejected cuts below. No id, severity, destination file, or new test.

A file under 200 lines is not called a god file here. `src/TcpFrameSender.cpp` is 199 lines and `src/main.cpp` is 167. Both were checked for two unrelated reasons. The second reason is either already in another file, or it is the same pipeline invariant. `include/AppConfig.h` is 251 lines and does mix languages. It is still not a god file. The mixes that look unrelated are pinned by asserts that cross the cut, or they ship in the same one-board image. Both reasons are named under Non-findings.

# Non-findings

Splits considered and rejected. The cited line is what makes the split a bad split.

1. Split `include/AppConfig.h` into capture, link, diagnostics, and task files. Two reasons are real and named. Reason one: where the board connects. `include/AppConfig.h:81-95` is `WIFI_SSID`, `WIFI_PASSWORD`, `SERVER_HOST`, `SERVER_PORT`. Reason two: how hard the sensor works. `include/AppConfig.h:114-178` is frame size, JPEG quality, buffer count, rotation, XCLK, `TARGET_FPS`, and `FRAME_INTERVAL_MS`. Those two edits do not share a formula. The split is still rejected. `include/AppConfig.h:129-133` says the buffer count must stay at least 2 because the camera task hands a buffer to `LatestFrameSlot` and the driver does not get it back until the TCP send finishes. `include/AppConfig.h:137-139` asserts that. `include/AppConfig.h:239-241` asserts `SENDER_TASK_PRIORITY > CAMERA_TASK_PRIORITY`. `include/AppConfig.h:12-30` treats FPS, size, quality, buffer count, and XCLK as one throttle list. `README.md:82` tells the maintainer to configure WiFi, server, camera id, size, quality, and FPS in this one file. A link-only header would not free the sender from `esp_camera.h`: `include/TcpFrameSender.h:8` already includes `CameraFrame.h`. Cutting the constants helps none of freshness, wedge, reconnect, or host tests. It hurts one maintainer and the small tree. Behavior that stays: one set of values, the asserts, `credentials.h` gitignored. No Fowler move. No characterization test, because there is no move.

2. Split `src/main.cpp` into a composition root, a capture-task file, and a sender-task file. Rejected. `src/main.cpp:16-17` is one `LatestFrameSlot` and one `TcpFrameSender` in the anonymous namespace. Both tasks close over them. `src/main.cpp:110-115` connects before `takeLatest`. `src/main.cpp:121-123` keeps the `CameraFrame` until the iteration ends, on every path. `src/TcpFrameSender.cpp:50-51` states the pair of that rule: the caller connects first, so a frame is never held across a reconnect. Separate task files make that order easier to break. `src/CameraManager.cpp:91-94` only gets one buffer. Pacing stays in the task on purpose (`src/main.cpp:99`, `vTaskDelayUntil` on `FRAME_INTERVAL_MS`). Moving the loop into `camera_manager` would give that module a second reason: driver init, and FreeRTOS pace. Behavior that stays: connect, then take, then send, then the destructor returns the buffer. No move.

3. Extract a JPGD writer, or a send port, from `TcpFrameSender`, and leave WiFi and TCP behind it. Rejected. The bytes already have an owner. `lib/frame_protocol/src/FrameProtocol.h:20-31` is `buildHeader` and `buildCameraId`. `src/TcpFrameSender.cpp:58-67` only supplies sequence, length, `millis()`, and `CAMERA_ID`, then writes header, camera id, and payload. A port would have one adapter, the `WiFiClient` at `include/TcpFrameSender.h:35`. WiFi and TCP are one link, not a mix to cut: `src/TcpFrameSender.cpp:34-39`. Diagnostics in `sendFrame` are counters and a log line for that same send, not a second model. Behavior that stays: two writes then the JPEG, no copy of the payload, sequence update where it is, disconnect on a failed send. No move.

4. Put `LatestFrameSlot` behind a semaphore port so the drop policy is host-tested, or pull the log line into a listener. Rejected. `src/LatestFrameSlot.cpp:25-36` moves the stale `CameraFrame` out under the mutex and returns it to the driver after the unlock, when `staleFrame` dies. The comment says the capture task must not call the driver while the sender can block on that mutex. A fake semaphore is a second adapter that this repo does not have. The debug line at `src/LatestFrameSlot.cpp:38-40` is the same drop, not a second reason to change the class. Behavior that stays: one slot, drop the unread frame, never a queue (`include/LatestFrameSlot.h:15-16`). No move.

5. Split `CameraFrame` into a portable buffer and an `esp_camera` adapter. Rejected. `include/CameraFrame.h:16-18` says there is no way to take the raw `camera_fb_t*` back out. `include/CameraFrame.h:56-61` is the only `esp_camera_fb_return`. A second type is either a second owner or a copy. A copy fights freshness and can wedge the driver. Hardware stays in `include/` and `src/`. The three libs stay free of `esp_camera`. No raw-pointer escape. No move.

6. Split `camera_manager` into pin wiring, rotation, and logging. Rejected. `src/CameraManager.cpp:9-37` fills one `camera_config_t`. Pins already have their file, `include/CameraPins.h`. `src/CameraManager.cpp:52-60` is `applyRotation` of that same startup. `src/CameraManager.cpp:40-41` keeps one format string so a field cannot be added to half of the camera log lines. One reason: start the one sensor and return one `CameraFrame`. No move.

7. Rename `lib/log_level` out of namespace `serial_log`, or fold it back into `src/SerialLog.cpp`. Rejected. `lib/log_level/src/LogLevel.h:19-22` is the arithmetic part of the same logger, with no `Serial` and no `millis`. `include/SerialLog.h:4` includes it. Folding it back would put Arduino on `test/test_log_level/test_log_level.cpp`. A new namespace would be a second term for `Level`. The kernel stays. No move.

8. Add bluetooth, a web UI, a repository, CQRS, event sourcing, or a second service as a missing context. Rejected. Board connectivity at `boards/goouuu_esp32_s3_cam.json:30-33` is not a firmware adapter. `README.md:47` is one TCP stream. `include/LatestFrameSlot.h:16` forbids a queue. One firmware env in `platformio.ini:5-8`. No second consumer of frames in this repo. The host tests consume the pure headers, not a second delivery path. No move.

9. Collapse the 20-byte prefix into one struct or one write so "header" and "prefix" are one word in code. Rejected. `lib/frame_protocol/src/FrameProtocol.h:8-10` is magic `0x4A504744`, header 16, camera id 4. `test/test_frame_protocol/test_frame_protocol.cpp:138-154` pins the concatenation, including the comment that `TcpFrameSender` emits them as two writes. `src/TcpFrameSender.cpp:65-67` is those two writes, then the payload. `README.md:51-65` is the same layout. Do not change the prefix. No move.

10. Include `AppConfig.h` from a native test so the backoff literals stop being duplicated. Rejected. `include/AppConfig.h:3-5` includes `Arduino.h`, `SerialLog.h`, and `esp_camera.h`. `platformio.ini:31-36` builds native tests without firmware sources, at `-std=gnu++11`. `test/test_timing/test_timing.cpp:42` uses `500` and `30000`. `include/AppConfig.h:203-208` uses the same numbers as `RECONNECT_BACKOFF_MIN_MS` and `RECONNECT_BACKOFF_MAX_MS`. That duplication is not a license to pull the camera header into the host test. The protocol characterization that must stay is `test/test_frame_protocol/test_frame_protocol.cpp`. No move.

# Skipped

`command -v ontoly` was not run. No shell in this worker. No `.ontoly` directory, and no repo text match. Risk of that gap: a binary could exist on `PATH` and this note would still say not runnable. Do not invent node ids to fill that.

Not compiled. Not `just test`. Not `wc`. Counts are last lines read. Commit `71e0ef4` was not checked. `include/credentials.h` and `../spycam` were not opened.

`ponytail` `SKILL.md` was read through line 60, not past the level table. `architecture-review` workflow, graph, and templates were not read. The skill says not to use it when Ontoly is absent. Evans and Fowler originals were not read. No page numbers.

Risk if a later edit ignores the non-findings: separating `CAMERA_FB_COUNT` from the sender, or taking a frame before `ensureConnected`, wedges the camera. `esp_camera_fb_get` then has nothing to fill. That is attribute 2.

Next: leave `include/` and `src/` unchanged until a second transport or a second board is actually in this repo.

Next action: do not split a firmware file and do not change the wire prefix. This note is the review. Firmware was not edited.

Where: `tasks/review-notes/07-embedded-cpp.md`. Baseline is main, commit 71e0ef4. One board. One TCP JPEG client. Pipeline stays camera task, then one-slot latest frame, then TCP sender.

1. Read `embedded-device-protocols` and both references.
2. Opened the other C and C++ skills named below. Dropped the ones that do not apply.
3. Read every requested firmware file. Checked the seven claimed line counts. All seven match.
4. Traced one owner from `esp_camera_fb_get` to `esp_camera_fb_return`, including the drop path and a failed send.
5. Rejected the splits below. No move.

# Files opened

Line counts are the last line read. Claimed counts: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. All seven match.

Skills, outside the repo:

- `/home/worxbend/.agents/skills/embedded-device-protocols/SKILL.md`
- `/home/worxbend/.agents/skills/embedded-device-protocols/references/camera-and-wire.md`
- `/home/worxbend/.agents/skills/embedded-device-protocols/references/board-contracts.md`
- `/home/worxbend/.agents/skills/cpp-obs-plugin-development/SKILL.md`
- `/home/worxbend/.agents/skills/lua-c-integration/SKILL.md`
- `/home/worxbend/.agents/skills/nim-c-interop/SKILL.md`
- `/home/worxbend/.agents/skills/nim-memory-management/SKILL.md`
- `/home/worxbend/.agents/skills/zig-build-and-memory/SKILL.md`
- `/home/worxbend/.agents/skills/compatibility-ports/SKILL.md`
- `/home/worxbend/.agents/skills/code-perfection/SKILL.md`
- `/home/worxbend/.agents/skills/code-perfection/references/smells.md`

Search, not a full read of every skill: `list_dir` on `/home/worxbend/.agents/skills`. C or C++ skill directories by name are `embedded-device-protocols`, `cpp-obs-plugin-development`, `lua-c-integration`, and `nim-c-interop`. Those four were opened. `nim-memory-management` and `zig-build-and-memory` were opened while checking nearby names. They are Nim and Zig. `compatibility-ports` and `code-perfection` were opened because this review is a protocol client and a smell pass. No other skill directory name in that listing is a C or C++ skill.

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

Not opened: `include/credentials.h` (gitignored at `.gitignore:6`). `AppConfig.h:7-9` includes it only when present. `.pio` was not opened. Arduino core and `esp32-camera` sources were not opened.

# Skill verdict (applies or does not, and why)

`embedded-device-protocols` applies. This is one ESP32-S3 camera client on PlatformIO. `platformio.ini:5-8` is `[env:esp32s3cam]`, `espressif32@6.7.0`, `board = goouuu_esp32_s3_cam`, `framework = arduino`. `justfile:3` defaults `PIO_FIRMWARE_ENV` to `esp32s3cam`. `boards/goouuu_esp32_s3_cam.json:45` names the board `GOOUUU ESP32-S3-CAM N16R8`. `boards/goouuu_esp32_s3_cam.json:16` is `BOARD_HAS_PSRAM`. `boards/goouuu_esp32_s3_cam.json:48` is 16 MB flash. The wire peer is a raw TCP JPEG stream, not a matrix opcode set. `README.md:47` says there is no HTTP, websocket, JSON, delimiter, or text framing.

`camera-and-wire` applies. JPGD prefix stays 20 bytes. `lib/frame_protocol/src/FrameProtocol.h:8-10` is `MAGIC_JPGD` `0x4A504744`, `HEADER_SIZE` 16, `CAMERA_ID_SIZE` 4. `README.md:51-62` is magic, sequence, JPEG length, millis, then camera id, then JPEG. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` pins header plus camera id as that 20-byte prefix. Do not change it. Do not merge it with a 32-byte MJPG stream.

`board-contracts` applies as a stop rule. Pin numbers live only in `include/CameraPins.h:6-22`. `src/CameraManager.cpp:14-29` only copies those constants into `camera_config_t`. Do not propose pin changes. Do not import another board's map. `platformio.ini:31-33` keeps native tests off the firmware sources (`test_build_src = false`). `lib/frame_protocol/src/FrameProtocol.h`, `lib/timing/src/Timing.h`, and `lib/log_level/src/LogLevel.h` include only `stdint.h` or `stddef.h`. They stay free of Arduino, FreeRTOS, and `esp_camera`.

`code-perfection` applies to the smell judgment. A smell is a hint. Confirm a cost before a move. No smell below had a cost that beat leaving the file. Cure for each considered split was Shotgun Surgery, Speculative Generality, or a second owner.

`compatibility-ports` applies only as the same stop rule: a move must not change JPGD bytes, field widths, or big-endian order. This review is not a port. Flix, chess, and JVM patterns were not imported.

`cpp-obs-plugin-development` does not apply. That skill is for in-process libobs and Qt OBS plugins: plugin fork, OBS build, frontend callbacks, CMake packaging. This repo has no libobs, no Qt, no OBS frontend, and no CMake plugin target. `platformio.ini:8` is Arduino. Do not import OBS output lifetimes, frontend thread handoff, or plugin packaging into this firmware.

`lua-c-integration` does not apply. It is the Lua C API (`lua_State`, stack, userdata). This tree has no Lua.

`nim-c-interop` does not apply. It is Nim `importc` / `exportc` against C. This tree has no Nim.

`nim-memory-management` does not apply. It is Nim ORC/ARC hooks. This tree has no Nim.

`zig-build-and-memory` does not apply. It is Zig 0.15 build and allocator rules. This tree has no Zig.

Ownership trace, from lines opened. One owner. `CameraFrame` is the only type that calls `esp_camera_fb_return`. The call is `include/CameraFrame.h:59`. There is no raw-pointer getter. `include/CameraFrame.h:16-18` forbids one.

- Allocate: `src/CameraManager.cpp:93` is `return CameraFrame(esp_camera_fb_get());`. A null pointer becomes an empty handle. `include/CameraFrame.h:49` is the bool check.
- Camera task: `src/main.cpp:78-89`. Empty capture is not put. A real frame is moved into `latestFrame.put`. The local is moved-from. Its destructor does not return a buffer.
- Drop path: `src/LatestFrameSlot.cpp:33-36` moves the slot's frame into `staleFrame`, then moves the new frame in, then leaves the mutex. `src/LatestFrameSlot.cpp:41` ends the block. `staleFrame`'s destructor returns the old driver buffer once. An empty previous slot does not call return. `src/LatestFrameSlot.cpp:16-22`: an empty put, or a put before `begin`, destroys the parameter on return, so a real buffer is still returned once. `src/main.cpp:141-143` reboots if `begin` fails, before either task runs.
- Wake order: `src/LatestFrameSlot.cpp:43` gives `frameReady_` after that block. The old buffer is already returned before the sender is woken.
- Borrow: `src/main.cpp:110-115` calls `ensureConnected` before `takeLatest`. `src/TcpFrameSender.cpp:128` and `src/TcpFrameSender.cpp:151` are the only `waitBackoff` calls. Both sit on the connect paths. Reconnect sleep does not hold a frame. `include/TcpFrameSender.h:20-23` says `sendFrame` borrows. `src/TcpFrameSender.cpp:42` takes `const CameraFrame &`.
- Send failure: `src/TcpFrameSender.cpp:65-74`. Three `sendAll` calls. Any false result increments `failedSends_`, logs, calls `disconnect`, returns false. `src/TcpFrameSender.cpp:103-108` is `client_.stop()`. A partial write closes the socket before the next header. `src/TcpFrameSender.cpp:160-186` loops until every byte is written, the peer is gone, or the send deadline passes. A short `write` only advances `sent`.
- Release on success and on every failure: `src/main.cpp:121-123`. The sender's `CameraFrame` dies at the end of the loop body. That includes `sendFrame` returning false, and the empty-payload or already-disconnected returns at `src/TcpFrameSender.cpp:46-54`. Those two returns write no bytes. The next loop calls `ensureConnected` only after that destructor. `src/TcpFrameSender.cpp:146` stops a dead socket before the next `connect`, still with no frame held.
- Early `!connected` return does not itself call `stop`. The socket close for that case is the next `ensureTcpConnected`. No bytes of that frame were written. The frame is not held across the later backoff.

Driver reuse of the pointer after `esp_camera_fb_return` was not checked in the Espressif driver. This repo's rule is the one in `include/CameraFrame.h:11-14`: an unreturned buffer wedges `esp_camera_fb_get`.

# Findings

None. Empty after the file list and the trace above. No move. No id, severity, destination file, or characterization test. A file under 200 lines was not treated as a god file. `include/AppConfig.h` is the only file over 200, and the length is one settings list plus the comments on that list, not two reasons to change.

# Non-findings

Splits considered and rejected. The line cited is what makes the split a bad split.

1. Split `include/AppConfig.h` because it is 251 lines (Large Class, Divergent Change). Rejected. `include/AppConfig.h:172` is `constexpr uint32_t FRAME_INTERVAL_MS = 1000 / TARGET_FPS;`. `include/AppConfig.h:174-178` asserts that pair stays non-zero. `include/AppConfig.h:12-30` is one throttle order: FPS, frame size, JPEG quality, frame-buffer count, then XCLK. `include/AppConfig.h:239-241` asserts the sender priority stays above the camera priority for that same pipeline. `README.md:82` tells the operator to change WiFi, server, camera id, frame size, JPEG quality, and target FPS in this one file. Cutting it splits one deployable. Behavior that must stay: those constants stay the single config. No Extract Class.

2. Extract a WiFi type out of `src/TcpFrameSender.cpp` (Divergent Change, Long Method). Rejected. The file is 199 lines, one sender. `README.md:29` says the sender task owns all network I/O. `src/TcpFrameSender.cpp:73` closes the socket after a failed frame send. `src/TcpFrameSender.cpp:116` closes that same socket before `WiFi.begin`. `src/TcpFrameSender.cpp:146` closes it before the next `connect`. One recovery path. A second class would put Shotgun Surgery on the close. Behavior that must stay: connect before borrow, `client_.stop()` after a partial or failed write, backoff only on the connect paths.

3. Extract `sendAll` behind a write-function port so a host test can fake a short write (Speculative Generality, Dubious Abstraction). Rejected. `src/TcpFrameSender.cpp:177` is the only `client_.write`. There is one `WiFiClient` and one caller. `platformio.ini:33` does not compile `src/` into the native tests. The byte contract is already pinned without a port: `test/test_frame_protocol/test_frame_protocol.cpp:141-154`. A fake transport would be a second abstraction for one board. Do not add it unless a later change actually edits the write loop. The characterization test that would have to exist before that move is a host test that feeds a short write, a zero write, and a mid-frame failure, and expects no further byte after the close. Stop condition: stop when that test calls the real `sendAll` loop. Do not add the port in this review.

4. Move `cameraTask` into `camera_manager` (Feature Envy). Rejected. `include/CameraManager.h:5-7` says the camera peripheral has nothing for an object to own. `src/CameraManager.cpp:66-94` is init and `esp_camera_fb_get`. `src/main.cpp:68-100` is the other reason: pace with `vTaskDelayUntil`, count failures, put into the slot. Merging them gives one file two reasons. Behavior that must stay: capture, then `put` of a moved `CameraFrame`, with the empty capture not stored.

5. Move `senderTask` into `TcpFrameSender` (Middle Man). Rejected. `src/main.cpp:110-123` is the order that keeps the buffer off the reconnect sleep: `ensureConnected`, then `takeLatest`, then `sendFrame`, then the handle dies at the end of the iteration. Hiding that order inside the sender couples `LatestFrameSlot` into the socket type. Behavior that must stay: that order, on one task, on this one board.

6. Add a `camera_fb_t*` escape, a `release()`, or a second return site (Indecent Exposure, Required Setup/Teardown). Rejected. `include/CameraFrame.h:16-18` says there is deliberately no raw pointer extract. `include/CameraFrame.h:30-45` hand-writes the moves because `platformio.ini:36` is `-std=gnu++11`, where a user destructor suppresses implicit moves. `include/CameraFrame.h:56-61` is the only return. A copy of the JPEG before send would be a second owner and a heap buffer this pipeline does not have. Behavior that must stay: move-only handle, destructor returns on success and on every failure, no use after return.

7. Replace `LatestFrameSlot` with a queue, or give `frameReady_` before the stale frame dies. Rejected. `include/LatestFrameSlot.h:15-16` says the slot holds the newest frame and never a queue. `src/LatestFrameSlot.cpp:33-43` returns the stale buffer, then gives the semaphore. Waking the sender earlier holds two driver buffers when `include/AppConfig.h:136` keeps `CAMERA_FB_COUNT` at 2, and it fights the no-PSRAM count of 1 at `include/AppConfig.h:149`. Behavior that must stay: one slot, drop by returning the old buffer exactly once, outside the mutex (`src/LatestFrameSlot.cpp:26-30`).

8. Split `lib/frame_protocol/src/FrameProtocol.h` or fold it into the sender. Rejected. The header is 33 lines and one reason: big-endian JPGD bytes. `src/TcpFrameSender.cpp:58-66` already calls `buildHeader` then `buildCameraId` as two writes. `test/test_frame_protocol/test_frame_protocol.cpp:44` and `:141-154` pin magic `0x4A504744` and the 20-byte concatenation. Moving the encoder into `src/` would pull it out of `just test`. Putting Arduino into that header would do the same. Behavior that must stay: 20-byte prefix, magic unchanged, payload length is JPEG bytes only.

9. Merge `lib/log_level` back into `SerialLog`, or split the four log functions into files (Lazy Class, Duplicate Code). Rejected. `lib/log_level/src/LogLevel.h:19-22` keeps `levelEnabled` free of Serial and millis so the host test can run. `test/test_log_level/test_log_level.cpp:15-44` is the 4x4 table. `src/SerialLog.cpp:72-102` is the Arduino `printf` wrappers. Look-alike signatures, one job: pass a level into `logMessage`. A file per wrapper does not earn its keep.

10. Move pin numbers, or "correct" them from another ESP32-S3 CAM layout. Rejected. `include/CameraPins.h:6-22` is the only numeric map. `README.md:11-15` repeats it as text. `src/CameraManager.cpp:14-29` does not invent a second map. `boards/goouuu_esp32_s3_cam.json` has no GPIO list. A pin rename can change the electrical result and still compile. Do not change pins in a structure pass.

11. Treat `test/README` as missing tests and add a firmware test target that includes `src/`. Rejected. `test/README` is the PlatformIO scaffold. The executed tests are `test/test_frame_protocol/test_frame_protocol.cpp`, `test/test_log_level/test_log_level.cpp`, and `test/test_timing/test_timing.cpp`. `platformio.ini:33` keeps `src/` out of the native env on purpose. `lib/timing/src/Timing.h:13-19` and `:34-38` are already covered for wraparound and for the double that must not overflow.

12. Introduce a repository, a domain event, an aggregate, or a second service for "capture" and "send". Rejected. `README.md:21-23` is the whole pipeline. `src/main.cpp:16-17` is the one slot and the one sender. There is one deployable.

Skipped: no `pio run`, no `pio test`, no `pio check`, no flash, no serial monitor, no read of `include/credentials.h`, no read of Arduino-ESP32 `WiFiClient.cpp`, no read of the Espressif camera driver. Risk: `src/TcpFrameSender.cpp:30` relies on `setTimeout` taking seconds, which `include/AppConfig.h:188-198` states and this review did not confirm against the core. Risk: the driver may reuse a returned `camera_fb_t*`; the firmware rule is still "return exactly once, then never touch it." Risk: host tests were not re-run, so this note does not claim a fresh `just test` result.

Next action: leave `include/`, `src/`, `lib/`, `test/`, `platformio.ini`, `justfile`, and `README.md` unchanged.

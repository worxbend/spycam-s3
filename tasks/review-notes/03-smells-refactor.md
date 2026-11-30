# Smell refactor review

Baseline read: working tree at review time. No firmware, test, config, or git edit.

Line counts are the last line number from the open, not the brief. They match the brief. `include/AppConfig.h` 251. `src/TcpFrameSender.cpp` 199. `src/main.cpp` 167. `test/test_frame_protocol/test_frame_protocol.cpp` 172. `src/SerialLog.cpp` 104. `src/CameraManager.cpp` 96. `src/LatestFrameSlot.cpp` 73.

## Files opened

Firmware:

- `include/AppConfig.h`
- `include/CameraFrame.h`
- `include/CameraManager.h`
- `include/CameraPins.h`
- `include/LatestFrameSlot.h`
- `include/SerialLog.h`
- `include/TcpFrameSender.h`
- `src/CameraManager.cpp`
- `src/LatestFrameSlot.cpp`
- `src/main.cpp`
- `src/SerialLog.cpp`
- `src/TcpFrameSender.cpp`
- `lib/frame_protocol/src/FrameProtocol.h`
- `lib/log_level/src/LogLevel.h`
- `lib/timing/src/Timing.h`
- `test/test_frame_protocol/test_frame_protocol.cpp`
- `test/test_log_level/test_log_level.cpp`
- `test/test_timing/test_timing.cpp`
- `platformio.ini`
- `justfile`
- `README.md`
- `boards/goouuu_esp32_s3_cam.json`

Skills, because the review names them:

- `/home/worxbend/.agents/skills/code-perfection/SKILL.md`
- `/home/worxbend/.agents/skills/code-perfection/references/smells.md`
- `/home/worxbend/.agents/skills/code-perfection/references/sources.md` (lines 1-80)
- `/home/worxbend/.agents/skills/refactoring-guru/SKILL.md`
- `/home/worxbend/.agents/skills/refactoring-guru/refactoring-guru.mini.md`
- `/home/worxbend/.agents/skills/refactoring-guru/references/catalog/struct-extract-class.md`
- `/home/worxbend/.agents/skills/refactoring-guru/references/catalog/struct-single-responsibility.md`
- `/home/worxbend/.grok/rules/voice.md`

Not opened: `include/credentials.h` (gitignored secrets), `code-perfection/references/rules.md` (no edit, no Scala), `lib/*/library.json`, `include/README`, `lib/README`, `test/README`.

## Skill verdict

`code-perfection` applies. This is a smell review of existing firmware. Rule used: a smell is a hint; change existing code only when the cost is real; do not redesign when the same complexity only moves. No line was edited, so the "new code gets no known smell" gate has nothing to mark.

`refactoring-guru` applies as the diagnose-and-stop gate. It does not apply as an edit. No smell had a smallest treatment that cut a present cost without moving the same code, adding a seam, or risking a pinned behavior. Trigger used, then rejected: more than one reason to change points at Extract Class. Escalate only when a smaller treatment is blocked. Here the smaller treatment is "the methods and the constexpr groups are already separated." Stop. Do not open a refactor.

Catalog names refused unless a present maintenance cost is named below: Long Method, Large Class, Primitive Obsession, Long Parameter List, Data Clumps, Flag Argument, Divergent Change, Duplicate Code, Data Class, Feature Envy, Inappropriate Intimacy, Hidden Dependencies, Speculative Generality, Dubious Abstraction.

## Findings

None.

`include/AppConfig.h` is the only file over 200 lines. It has more than one reason to change. `src/TcpFrameSender.cpp` is 199 lines and also has more than one reason to change. Both hints are real. Both splits fail the cost test. They are non-findings NF1 and NF2, not work items. No other file pairs a catalog smell with a cost that a move would reduce.

## Non-findings

### NF1. `include/AppConfig.h` divergent change. Split rejected.

Smell hint: Divergent Change. File is 251 lines, so the under-200 exemption does not apply. Two unrelated reasons, from the code:

1. Deploy and link identity. Credential bridge and station secrets at `include/AppConfig.h:37-63` and `include/AppConfig.h:81-87`. Receiver and camera id at `include/AppConfig.h:89-99`. Changes when the AP or the TCP peer changes.
2. Capture workload. Frame size, JPEG quality, buffer count, rotation, XCLK, `TARGET_FPS`, and `FRAME_INTERVAL_MS` at `include/AppConfig.h:122-172`. Changes when the picture, RAM path, or heat changes.

A third reason sits in the same header: FreeRTOS stack, priority, and core at `include/AppConfig.h:213-249`. Log baud, level, and status interval are a fourth, at `include/AppConfig.h:101-112`.

Bad-split lines:

- `include/AppConfig.h:14-30` is one tune procedure: FPS, then frame size, then JPEG quality, then "do not drop `CAMERA_FB_COUNT` below 2", then XCLK. Those constants are one change story. Scattering them is shotgun surgery for the only tune the file documents.
- `include/AppConfig.h:172` derives `FRAME_INTERVAL_MS` from `TARGET_FPS` in the same namespace. `src/main.cpp:99` paces capture with it. `src/TcpFrameSender.cpp:94` compares send time to it. A capture-vs-sender cut still leaves the sender including the capture header for one derived constant.
- `include/AppConfig.h:239-241` asserts `SENDER_TASK_PRIORITY > CAMERA_TASK_PRIORITY`. Cutting task constants apart splits one invariant.
- `README.md:82` names one edit site: "Configure WiFi, server address, camera id, frame size, JPEG quality, and target FPS in `include/AppConfig.h`." The operator change is "this board", not two bounded contexts.
- `include/AppConfig.h:4-5` includes `Arduino.h`, `SerialLog.h`, and `esp_camera.h` because `framesize_t` and `serial_log::Level` are the constant types (`include/AppConfig.h:108`, `include/AppConfig.h:122`). Those constants cannot move into `lib/` without pulling hardware into a native-tested library. `platformio.ini:33` sets `test_build_src = false`. A host characterization test cannot include this header.

Maintenance cost of leaving it: a capture edit and a credential edit touch one header, and `src/CameraManager.cpp:3` includes that header while only reading capture constants (`src/CameraManager.cpp:30-34`, `src/CameraManager.cpp:83-84`). That is review noise, not tangled behavior. The header has no functions. Extract Class would relocate constexpr values and `static_assert`s. Same complexity, more includes.

Treatment: smaller treatment is enough. Do not Extract Class. Do not Introduce Parameter Object for host/port or the backoff pair. One call site each (`src/main.cpp:17`, `src/TcpFrameSender.cpp:16`).

Behavior that must stay: `CAMERA_FB_COUNT >= 2` (`include/AppConfig.h:137-139`). `TARGET_FPS` in 1..1000 so `FRAME_INTERVAL_MS` is not zero (`include/AppConfig.h:174-178`). `SEND_TIMEOUT_MS` whole seconds (`include/AppConfig.h:196-198`). Backoff max at least min (`include/AppConfig.h:210-211`). Sender priority above camera priority (`include/AppConfig.h:239-241`). Credential macros undefined after the copy (`include/AppConfig.h:57-63`). No secrets copied into git.

Destination files considered and rejected: `include/CaptureConfig.h`, `include/LinkConfig.h`, a task-map header.

Characterization test before any future move: none exists on the host, and the cross-field pins are already the `static_assert`s above. Do not add a test that includes `AppConfig.h` from `test/test_*`. Stop condition: stop now. Reopen only if a second board needs a different subset of these constants. One board is the current scope.

### NF2. `TcpFrameSender` feature mix. Split rejected.

Smell hint: Divergent Change on one type. `src/TcpFrameSender.cpp` is 199 lines. `include/TcpFrameSender.h` is 41. Under 200 is not an automatic pass, because two reasons are present. It is also not a god file that needs a new type.

Two unrelated reasons, from the code:

1. WiFi station association. `src/TcpFrameSender.cpp:26-28` sets STA mode, sleep, and persistence. `src/TcpFrameSender.cpp:110-138` disconnects, calls `WiFi.begin` with `app_config::WIFI_SSID` and `app_config::WIFI_PASSWORD`, and polls status. Changes when the AP policy changes.
2. JPGD byte send. `src/TcpFrameSender.cpp:56-67` builds the 16-byte header and the 4-byte camera id and writes them, then the payload. `src/TcpFrameSender.cpp:160-187` chunks the write. Changes when chunking or the send timeout changes. The wire layout itself is not here. It is `lib/frame_protocol/src/FrameProtocol.h:8-31`.

TCP session (`src/TcpFrameSender.cpp:140-158`, `src/TcpFrameSender.cpp:103-108`) and the counters (`src/TcpFrameSender.cpp:70-92`) are further mixes. They are not separate owners.

Bad-split lines:

- `src/TcpFrameSender.cpp:116` calls `disconnect()` from inside `ensureWifiConnected()`. Station loss stops the TCP socket on purpose. A `WifiStation` type that does not know `client_` still leaves that policy in the sender. The move does not remove the reason to edit the sender.
- One backoff serves every failure and success. WiFi timeout waits at `src/TcpFrameSender.cpp:128`. WiFi success resets at `src/TcpFrameSender.cpp:136`. TCP failure waits at `src/TcpFrameSender.cpp:151`. TCP success resets at `src/TcpFrameSender.cpp:156`. A good send resets at `src/TcpFrameSender.cpp:78`. `waitBackoff` and `resetBackoff` are `src/TcpFrameSender.cpp:189-198`. Splitting station from session splits one backoff state.
- The status line at `src/TcpFrameSender.cpp:86-91` logs `sentFrames_`, `failedSends_`, sequence, `WiFi.RSSI()`, and the task stack watermark together. A counter type still has to call WiFi and FreeRTOS. Same mix, extra type.
- `src/TcpFrameSender.cpp:50-54` refuses to reconnect inside `sendFrame`. `src/main.cpp:110-123` connects first, then takes a frame, then sends. The frame returns to the driver when the loop iteration ends (`src/main.cpp:121-123`). `include/AppConfig.h:129-133` says the buffer stays out of the driver until the send finishes, which is why `CAMERA_FB_COUNT` is at least 2. Folding WiFi connect into `sendFrame` would hold that buffer across the WiFi wait. That is a behavior change, not a cleanup.
- `lib/frame_protocol/src/FrameProtocol.h:3-4` includes only `stddef.h` and `stdint.h`. `src/TcpFrameSender.cpp:165-179` uses `client_`, `millis()`, `vTaskDelay`, and `serial_log`. Moving `sendAll` into `lib/frame_protocol` puts Arduino and FreeRTOS into the native-tested library.

Methods are already the small split: `ensureWifiConnected`, `ensureTcpConnected`, `sendFrame`, `sendAll` (`include/TcpFrameSender.h:27-30`). Extract Class, or Move Function into a new type, only relocates those bodies.

Treatment: smaller treatment is enough. Do not Extract Class. Do not add a fake `WiFiClient` port so a test can be written. That port is new design, not a characterization of current code.

Behavior that must stay:

- Failed and empty sends do not reconnect inside `sendFrame` (`src/TcpFrameSender.cpp:46-54`, `src/TcpFrameSender.cpp:70-74`).
- `sequence_++` happens before the writes (`src/TcpFrameSender.cpp:56`). A failed send still consumes that sequence. Do not "fix" the gap in a refactor.
- Wire prefix stays two writes, header then camera id (`src/TcpFrameSender.cpp:65-67`). Magic `0x4A504744`, header 16 bytes, camera id 4 bytes, big-endian (`lib/frame_protocol/src/FrameProtocol.h:8-10`, `lib/frame_protocol/src/FrameProtocol.h:20-26`). The 20-byte prefix is the concatenation pinned by `test/test_frame_protocol/test_frame_protocol.cpp:138-154`. Do not change `HEADER_SIZE` to 20. Do not merge the two writes to "match" the word prefix.
- `client_.stop()` on disconnect even after FIN (`src/TcpFrameSender.cpp:103-108`).
- Chunk size stays 4096 (`src/TcpFrameSender.cpp:9`, `src/TcpFrameSender.cpp:176`). Zero-write spins until `SEND_TIMEOUT_MS` (`src/TcpFrameSender.cpp:170-180`).

Destination files considered and rejected: `include/WifiStation.h` plus `src/WifiStation.cpp`, a JPGD writer type, a sender-stats type.

Characterization test before any future move: do not add one that needs a socket fake. The host oracle for the prefix is already `test/test_frame_protocol/test_frame_protocol.cpp:141-154`. It does not cover WiFi, TCP, counters, or backoff policy. Stop condition: stop now. Reopen only if a second transport must send the same JPGD bytes without this STA socket. One TCP client is the current scope.

### NF3. `makeCameraConfig(bool hasPsram)` is not a flag-argument split.

`src/CameraManager.cpp:9` takes `bool hasPsram`. `src/CameraManager.cpp:32-36` uses it for frame size, buffer count, and buffer location. One caller, `src/CameraManager.cpp:70`, passes `psramFound()`.

Bad-split line: `src/CameraManager.cpp:12-29`. The pin list is the same in both modes. Remove Flag Argument would copy that list into two functions. Two modes are the hardware fact, not a behavior flag passed through the app. Treatment: smaller treatment is enough.

Behavior that must stay: PSRAM path uses `CAMERA_FRAME_SIZE`, `CAMERA_FB_COUNT`, and `CAMERA_FB_IN_PSRAM`. No-PSRAM path uses the `*_NO_PSRAM` constants and `CAMERA_FB_IN_DRAM` (`src/CameraManager.cpp:32-36`). Rotation stays `applyRotation` on the sensor (`src/CameraManager.cpp:52-59`, `src/CameraManager.cpp:84`).

### NF4. Do not move `cameraTask` out of `src/main.cpp`.

`src/main.cpp` is 167 lines. `cameraTask` is `src/main.cpp:68-101`. `senderTask` is `src/main.cpp:103-125`. Two loops, one composition root.

Bad-split line: `include/CameraManager.h:5-7`. The camera unit is free functions because the driver owns the peripheral. Moving the task in would mix slot handoff, capture counters, and `vTaskDelayUntil` pacing with `esp_camera_init`. The file's one reason is "start this board's two tasks."

Behavior that must stay: capture task puts a `CameraFrame` into `LatestFrameSlot` (`src/main.cpp:89`). Sender takes, then sends, and does not release by hand (`src/main.cpp:115-123`). `CameraFrame` remains the only `esp_camera_fb_return` owner (`include/CameraFrame.h:16-18`, `include/CameraFrame.h:56-61`). No raw-pointer escape.

### NF5. Do not enrich `AppConfig` and do not wrap the serial logger.

Data Class does not fit. The constants have no behavior to pull in. Station and capture behavior are hardware side effects in `src/TcpFrameSender.cpp:110-138` and `src/CameraManager.cpp:66-88`. Moving either into the config header pulls `WiFi.h` or more driver calls into every includer.

Duplicate Code does not fit the four `serial_log` wrappers (`src/SerialLog.cpp:72-102`). The format, truncation, and timestamp live once in `logMessage` (`src/SerialLog.cpp:30-48`). A class around `va_list` does not remove a reason to change.

Bad-split line for a logger merge: `lib/log_level/src/LogLevel.h:19-22`. `levelEnabled` stays free of `Serial` and `millis()` so `test/test_log_level/test_log_level.cpp` can run on the host. `README.md:41` says "The two directories under `lib/`". The tree has three: `frame_protocol`, `timing`, `log_level`. That sentence is stale. Do not use it as a reason to fold `log_level` into `src/SerialLog.cpp`. Do not edit the README as part of a smell move.

### NF6. Do not split `lib/timing` or dry the protocol tests.

`lib/timing/src/Timing.h` holds `IntervalTimer` and `Backoff`. Two types, 49 lines, no shared fields. A backoff change does not edit `due()`. Two headers would move the same types. Host proof already exists: `test/test_timing/test_timing.cpp:30-38` (millis wrap) and `test/test_timing/test_timing.cpp:74-82` (no overflow on double).

`test/test_frame_protocol/test_frame_protocol.cpp` is 172 lines of literal expected bytes. `test/test_frame_protocol/test_frame_protocol.cpp:20-23` says the bytes are compared to literals so a second encoder in the test cannot hide a bug. Do not extract a shared expected-header helper. Do not collapse the 4x4 level table in `test/test_log_level/test_log_level.cpp:10-13`.

### NF7. Hidden `app_config` use inside `TcpFrameSender` stays.

`include/TcpFrameSender.h:12` takes only host and port. The cpp reads SSID, password, timeouts, camera id, frame interval, and backoff from `app_config` (`src/TcpFrameSender.cpp:16-19`, `src/TcpFrameSender.cpp:62`, `src/TcpFrameSender.cpp:119`). Hidden Dependencies is the hint. Introduce Parameter Object would copy `AppConfig` into a new struct with one caller (`src/main.cpp:17`). Same clump, new type. One deployable. Treatment: smaller treatment is enough.

Stop for the whole note: no smell move. Next edit, if any, is a behavior change with its own test, not a file split of these types.

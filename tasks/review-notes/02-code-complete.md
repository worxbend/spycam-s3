# Code Complete review

Next action: slide `setNoDelay` and `setTimeout` to the success path of `ensureTcpConnected`. Do not add a type.

Line counts below were counted from the files in this pass. They match the brief.

## Files opened

Firmware and project files:

- `/home/worxbend/Projects/spycam-s3/include/AppConfig.h` (251)
- `/home/worxbend/Projects/spycam-s3/include/CameraFrame.h` (66)
- `/home/worxbend/Projects/spycam-s3/include/CameraManager.h` (13)
- `/home/worxbend/Projects/spycam-s3/include/CameraPins.h` (24)
- `/home/worxbend/Projects/spycam-s3/include/LatestFrameSlot.h` (25)
- `/home/worxbend/Projects/spycam-s3/include/SerialLog.h` (17)
- `/home/worxbend/Projects/spycam-s3/include/TcpFrameSender.h` (41)
- `/home/worxbend/Projects/spycam-s3/include/README`
- `/home/worxbend/Projects/spycam-s3/src/CameraManager.cpp` (96)
- `/home/worxbend/Projects/spycam-s3/src/LatestFrameSlot.cpp` (73)
- `/home/worxbend/Projects/spycam-s3/src/main.cpp` (167)
- `/home/worxbend/Projects/spycam-s3/src/SerialLog.cpp` (104)
- `/home/worxbend/Projects/spycam-s3/src/TcpFrameSender.cpp` (199)
- `/home/worxbend/Projects/spycam-s3/lib/frame_protocol/src/FrameProtocol.h` (33)
- `/home/worxbend/Projects/spycam-s3/lib/frame_protocol/library.json`
- `/home/worxbend/Projects/spycam-s3/lib/log_level/src/LogLevel.h` (28)
- `/home/worxbend/Projects/spycam-s3/lib/log_level/library.json`
- `/home/worxbend/Projects/spycam-s3/lib/timing/src/Timing.h` (49)
- `/home/worxbend/Projects/spycam-s3/lib/timing/library.json`
- `/home/worxbend/Projects/spycam-s3/lib/README`
- `/home/worxbend/Projects/spycam-s3/test/test_frame_protocol/test_frame_protocol.cpp` (172)
- `/home/worxbend/Projects/spycam-s3/test/test_log_level/test_log_level.cpp` (68)
- `/home/worxbend/Projects/spycam-s3/test/test_timing/test_timing.cpp` (98)
- `/home/worxbend/Projects/spycam-s3/test/README`
- `/home/worxbend/Projects/spycam-s3/platformio.ini` (36)
- `/home/worxbend/Projects/spycam-s3/justfile` (76)
- `/home/worxbend/Projects/spycam-s3/README.md` (100)
- `/home/worxbend/Projects/spycam-s3/boards/goouuu_esp32_s3_cam.json` (55)

Socket contract, installed Arduino-ESP32 core `framework-arduinoespressif32` 3.20016.0. `AppConfig.h` already cites `WiFiClient.cpp:325`. That line in this tree is `setTimeout`.

- `/home/worxbend/.platformio/packages/framework-arduinoespressif32/package.json`
- `/home/worxbend/.platformio/packages/framework-arduinoespressif32/libraries/WiFi/src/WiFiClient.h`
- `/home/worxbend/.platformio/packages/framework-arduinoespressif32/libraries/WiFi/src/WiFiClient.cpp`
- `/home/worxbend/.platformio/packages/framework-arduinoespressif32/tools/sdk/esp32s3/include/esp32-camera/driver/include/esp_camera.h` (frame buffer struct and `esp_camera_fb_get`)

`include/credentials.h` was not opened. It is gitignored.

## Skill verdict

Applies. This pass judges routine cohesion, names, the host/port/timeout clump, control flow in `sendAll` and `takeLatest`, and the JPEG, WiFi, and socket trust boundaries.

It does not apply as a demand for a class per routine. Namespaces are already the boundary: `camera_manager`, `serial_log`, `app_config`, `frame_protocol`, `timing`. One board, one firmware. A new type is justified only when a routine cannot state the defect without it. None of the rejected splits below need one.

`AppConfig.h` is 251 lines and is not a god file. `TcpFrameSender.cpp` is 199 lines and is not a god file. Reasons are under non-findings.

One move falls out. `begin` applies TCP socket options before a socket exists, ignores the result, and the next `connect` overwrites the timeout those calls stored.

## Findings

### CC-1

- **Severity:** Major
- **Smell:** McConnell barricade on the wrong side of the boundary. The external call's failure is ignored. Fowler name for the edit: Slide Statements.
- **Where:** `src/TcpFrameSender.cpp:29` and `src/TcpFrameSender.cpp:148`. The comment that will lie until it is fixed: `include/AppConfig.h:190`.

- **Evidence:** `begin` runs both calls before any `connect`:

```cpp
client_.setNoDelay(true);
client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000);
```

`ensureTcpConnected` then opens the socket with a different timeout:

```cpp
const bool connected = client_.connect(host_, port_, app_config::TCP_CONNECT_TIMEOUT_MS);
```

`AppConfig.h:190` says this is what arms the socket: "TcpFrameSender passes SEND_TIMEOUT_MS / 1000 to WiFiClient::setTimeout()". The unit note matches the core. The effect does not.

Installed `WiFiClient::setTimeout` (`WiFiClient.cpp:325`) stores `_timeout` and calls `setsockopt` only when a descriptor exists. Otherwise it returns 0:

```cpp
if(fd() >= 0) {
    ...
    return setSocketOption(SO_SNDTIMEO, (char *)&tv, sizeof(struct timeval));
}
else {
    return 0;
}
```

`fd()` is -1 while `clientSocketHandle` is null (`WiFiClient.cpp:611`). `begin` runs in that state. The 0 return is "no descriptor", and `begin` ignores it.

`setNoDelay` is not stored on the object. `WiFiClient.h:42` holds `clientSocketHandle`, `_rxBuffer`, `_connected`, and `_timeout` only. `setNoDelay` (`WiFiClient.cpp:358`) calls `setsockopt` immediately. On this path that is `setsockopt(-1, ...)`. `connect` does not reapply it. The `TCP_NODELAY` line in `connect` is commented out (`WiFiClient.cpp:286`).

The three-argument `connect` (`WiFiClient.cpp:302`) assigns `_timeout = timeout_ms` and the IP `connect` (`WiFiClient.cpp:221`) sets `SO_SNDTIMEO` from that value (`WiFiClient.cpp:282`). The value that sticks is `TCP_CONNECT_TIMEOUT_MS`, not `SEND_TIMEOUT_MS`. Each reconnect builds a new socket (`WiFiClient.cpp:223`) after `stop` (`TcpFrameSender.cpp:107`). Options must be applied on that socket, every time.

`write` uses `MSG_DONTWAIT` (`WiFiClient.cpp:416`). `SO_SNDTIMEO` does not bound that loop. The deadline that actually runs is the `millis` test in `sendAll` (`TcpFrameSender.cpp:170`).

- **Maintenance cost:** The comment and the two calls say Nagle is off and the send socket timeout is `SEND_TIMEOUT_MS` whole seconds. Neither is true for the descriptor that carries frames. A later edit that deletes the `millis` test as "already handled by `setTimeout`" removes the only send deadline this file enforces. `setNoDelay`'s failure is the normal path, so there is no log.

- **Behavior that must stay:**
  - `connect` keeps `app_config::TCP_CONNECT_TIMEOUT_MS` as its third argument. Do not pass `SEND_TIMEOUT_MS` there.
  - `sendAll` keeps the `millis` comparison against `SEND_TIMEOUT_MS`, the chunk size 4096, and the 0-write retry.
  - A failed `sendAll` still goes through `disconnect` in `sendFrame` (`TcpFrameSender.cpp:70`).
  - JPGD prefix stays 20 bytes, magic `0x4A504744`, big-endian, header then camera id as two writes (`TcpFrameSender.cpp:65`, `FrameProtocol.h:8`).
  - `CameraFrame` stays the only `esp_camera_fb_return` (`CameraFrame.h:59`).
  - `WiFi.mode`, `WiFi.setSleep(false)`, and `WiFi.persistent(false)` stay in `begin`. Those do not need a TCP descriptor.
  - The `static_assert` on whole-second `SEND_TIMEOUT_MS` stays (`AppConfig.h:196`). `setTimeout` still takes seconds once it runs on a live socket.
  - Accidental Nagle-on is not a behavior to preserve. The call is already there. After the slide, `TCP_NODELAY` will actually be set. That is the change.

- **Treatment:** Fowler Slide Statements. Move `client_.setNoDelay(true)` and `client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000)` from `begin` to immediately after `connect` returns true inside `ensureTcpConnected`. Reapply them on every successful connect, because the descriptor is new. McConnell: that is the barricade, the first point `fd()` is valid. One place, not both. No new class. No parameter object.

- **Destination files:** `src/TcpFrameSender.cpp`. `include/AppConfig.h` for the comment at lines 188-193 only, so it says the options run after `connect` and that `sendAll`'s `millis` test is still the send deadline.

- **Characterization test to add before the move:** Do not add one. No host test can construct `WiFiClient` without Arduino, and `test/` must stay free of it. The characterization is the three current sites, which the move must not blur:
  - `begin` is the only caller of `setNoDelay` and `setTimeout` today (`TcpFrameSender.cpp:29`).
  - `connect` is called with `TCP_CONNECT_TIMEOUT_MS` (`TcpFrameSender.cpp:148`).
  - `sendAll` compares against `SEND_TIMEOUT_MS` (`TcpFrameSender.cpp:170`).
  After the slide, the last two sites are unchanged. `test_frame_protocol`, `test_timing`, and `test_log_level` stay as they are. Stop rather than add a fake socket.

- **Stop condition:** Stop when those two calls run only after `connect` has returned true, `begin` no longer calls them, and the `AppConfig.h` comment matches that order. Stop earlier if the edit adds a type, a mock `Client`, a raw `send` loop, or a change to the 20-byte prefix.

### CC-2

- **Severity:** Minor
- **Smell:** McConnell stale comment. The portability rule is stated for a count the tree no longer matches.
- **Where:** `README.md:34` and `README.md:41`.

- **Evidence:** The layout names two portable libraries and the next paragraph says "The two directories under `lib/`". The tree has three. `lib/log_level/src/LogLevel.h:1` includes only `stdint.h`. `lib/log_level/library.json` states the same freestanding rule as `frame_protocol` and `timing`. `test/test_log_level/test_log_level.cpp` is the host test that rule exists to keep.

- **Maintenance cost:** A later edit can include Arduino from `LogLevel.h` and believe the README's rule does not cover it. That drops `just test` for the level predicate (`LogLevel.h:23`).

- **Behavior that must stay:** `LogLevel.h`, `FrameProtocol.h`, and `Timing.h` stay free of Arduino, FreeRTOS, and `esp_camera`. Do not move `log_level` under `include/`. Do not merge `levelEnabled` back into `SerialLog.cpp`.

- **Treatment:** McConnell: fix the comment so it matches the code. Not Extract Class. Not a code move.

- **Destination files:** `README.md` only. The layout block and the "two directories" sentence.

- **Characterization test to add before the move:** None. `test_log_level.cpp` already pins `levelEnabled`. Do not move those tests.

- **Stop condition:** Stop when the layout list and the plain-C++11 sentence name `frame_protocol`, `timing`, and `log_level`. Stop earlier if the edit touches a header.

## Non-findings

Splits and checks considered and rejected. The cited line is what makes the split a bad one.

1. **Do not split `AppConfig.h`.** Two reasons considered: network knobs (`AppConfig.h:81`, SSID through backoff) and camera workload (`AppConfig.h:122`, frame size through `FRAME_INTERVAL_MS`). Bad split because the tuning order at `AppConfig.h:17` walks FPS, then frame size, then JPEG quality, then forbids lowering `CAMERA_FB_COUNT`, then XCLK, as one procedure. `static_assert`s at `AppConfig.h:174`, `AppConfig.h:196`, `AppConfig.h:210`, and `AppConfig.h:239` bind values a split would separate from their checks. One reason to change: the operating point of this one image. 251 lines of named constants plus those checks is not a god file.

2. **Do not introduce a parameter object for host, port, and the timeouts.** Host and port are passed once (`main.cpp:17`, from `AppConfig.h:91`) and used once (`TcpFrameSender.cpp:148`). The timeouts are not that pair. WiFi wait uses `WIFI_CONNECT_TIMEOUT_MS` (`TcpFrameSender.cpp:122`). Connect uses `TCP_CONNECT_TIMEOUT_MS` (`TcpFrameSender.cpp:148`). The send deadline uses `SEND_TIMEOUT_MS` (`TcpFrameSender.cpp:170`). Different peers, and the seconds unit applies only to `setTimeout` (`AppConfig.h:196`). One source of truth already. A struct adds a type and removes no defect.

3. **Do not extract a WiFi type out of `TcpFrameSender`.** `ensureConnected` (`TcpFrameSender.cpp:34`) is the one question `senderTask` asks (`main.cpp:110`). The WiFi failure path stops the TCP client and then associates (`TcpFrameSender.cpp:116`). One reconnect policy. 199 lines, one stage. Not a god file.

4. **Do not split `sendAll`.** Init, test, and update are in one loop (`TcpFrameSender.cpp:162`). A short write advances `sent`. A 0 write waits. Timeout and a dead socket return false. Chunk size is already the named constant at `TcpFrameSender.cpp:9`. Extracting the chunk math hides the only loop. An extra `written > chunkLen` branch is not justified by this core: `write` adds `send` results and stops at `totalBytesSent >= size` (`WiFiClient.cpp:417`).

5. **Do not rewrite `sendAll` onto `lwIP send` because `write` can return 0 after a partial send.** `WiFiClient.cpp:411` returns 0 and drops `totalBytesSent` when `select` fails. The retry at `TcpFrameSender.cpp:178` is the right response when nothing was sent (`WiFiClient.cpp:397`, and the fall-through at `WiFiClient.cpp:442`). The caller cannot tell those returns apart. Failing the link on every 0, or replacing `WiFiClient::write`, changes the steady-state retry. Not a move in this file.

6. **Do not delete the `millis` test after CC-1.** `write` can reset its own retry on any progress (`WiFiClient.cpp:423`) and waits inside `select` (`WiFiClient.cpp:408`, `WIFI_CLIENT_SELECT_TIMEOUT_US` at `WiFiClient.cpp:28`). `setTimeout` does not cap that. `TcpFrameSender.cpp:170` stays.

7. **Do not collapse `takeLatest` to one semaphore take.** The empty continue at `LatestFrameSlot.cpp:69` is the race absorber. `put` gives `frameReady_` outside the mutex (`LatestFrameSlot.cpp:43`) after the swap (`LatestFrameSlot.cpp:33`). A take that already consumed the previous give can observe the new give and then move out a frame that a later take will not find. Returning that empty handle would burn the caller's wait as a false timeout. The deadline math at `LatestFrameSlot.cpp:55` is what must stay. The `for (;;)` exits are all "no frame". Clear enough. No flag.

8. **Do not extract a shared locked swap for `put` and `take`.** `put` must drop the stale frame outside the lock (`LatestFrameSlot.cpp:26`). `take` must return the moved frame (`LatestFrameSlot.cpp:64`). The two critical sections are asymmetric on purpose. One helper would hide the comment that keeps `esp_camera_fb_return` off the mutex.

9. **Do not reject the WiFi placeholder with a new type, a `#error`, or a string compare.** `AppConfig.h:41` is the barricade that builds without `credentials.h`. Absent macros become `"<SSID>"` and `"<PASSWORD>"`. `ensureWifiConnected` hands those to `WiFi.begin` (`TcpFrameSender.cpp:119`) and treats failure as timeout plus backoff (`TcpFrameSender.cpp:126`). That is the external system checking the credential. An empty password stays legal (`AppConfig.h:85`). Do not log the password. A compile error would break a tree that is supposed to build without secrets.

10. **Do not add a JPEG SOI check, a max-length type, or a second length barricade in `capture`.** The sensor format is `PIXFORMAT_JPEG` (`CameraManager.cpp:31`). The socket barricade rejects a null or zero payload before any header byte (`TcpFrameSender.cpp:46`). `camera_fb_t::len` is `size_t` (`esp_camera.h:165`) and the header field is `uint32` (`FrameProtocol.h:24`). No opened file shows a wider length on this target. A content check would be a second protocol. Keep the two writes (`README.md:65`, `test_frame_protocol.cpp:138`).

11. **Do not move `cameraTask` and `senderTask` out of `main.cpp`.** Both close over `latestFrame` and `sender` (`main.cpp:16`). They are the pipeline wiring, not two modules. A new shared owner is a seam this board does not have. `sendFrame`'s ignored bool at `main.cpp:123` is fine: failure handling, including `disconnect`, is inside `sendFrame` (`TcpFrameSender.cpp:70`), and the empty-payload false at `TcpFrameSender.cpp:46` must not disconnect.

12. **Do not merge `serial_log::error`, `warn`, `info`, and `debug`.** The wrappers (`SerialLog.cpp:72`) are the varargs boundary. The predicate is already outside Arduino (`LogLevel.h:23`) and pinned by `test_log_level.cpp`. A level argument at every call site is a flag argument.

13. **Do not table-drive `applyRotation`.** Four enum values, two booleans (`CameraManager.cpp:54`). They match the enum comments (`AppConfig.h:70`). A table is not clearer. A null `esp_camera_sensor_get` still returns true (`CameraManager.cpp:80`) because frame size and quality were already in the config passed to `esp_camera_init` (`CameraManager.cpp:32`). Failing boot on a null sensor would change a path that currently still starts the camera. Do not extract the flip pair into `lib/` for a host test.

14. **Do not add a raw-pointer escape on `CameraFrame`.** The only `esp_camera_fb_return` is `returnToDriver` (`CameraFrame.h:59`). Call sites use `data` and `size` (`CameraFrame.h:51`) or move the handle.

15. **Do not move the task-local delays into `AppConfig`.** `kFatalRestartDelayMs`, `kBootBannerDelayMs`, `kCaptureRetryDelayMs`, `kFrameWaitMs`, and `kIdleLoopDelayMs` each have one use (`main.cpp:20`). Smallest scope. The 5 ms and 250 ms literals inside `TcpFrameSender.cpp:123` and `TcpFrameSender.cpp:179` also have one use each, next to the loop that gives them meaning. Naming them does not remove a defect. Left alone.

16. **Do not move `sequence_++` to after a successful send.** It runs only after the empty-payload and connected checks (`TcpFrameSender.cpp:56`). A failed send consumes a sequence and then `disconnect`s. `README.md:78` says the sequence exists to show drops. Reusing the number after a partial write would hide one.

17. **Do not merge camera pins into `AppConfig`.** Pin assignment is the board wiring (`CameraPins.h:6`). `README.md:17` says a different vendor layout changes only that file. `AppConfig` is the operating point.

18. **Do not treat `LatestFrameSlot::begin` partial allocation as a move.** If the second semaphore fails, the first leaks (`LatestFrameSlot.cpp:9`). The only caller fatals and restarts (`main.cpp:141`). `put` and `take` both refuse a half-initialized slot (`LatestFrameSlot.cpp:20`, `LatestFrameSlot.cpp:48`). Cleanup on a reboot path is not a new routine.

Names that were judged and left: `staleFrame`, `payloadLen`, `frameReady_`, `backoff_`, `kSendChunkSize`, and the `_MS` suffixes. `startedAt` is local, typed `TickType_t` in `takeLatest` and `uint32_t` from `millis` in the sender. The type is in the same function. No rename pass.

## Skipped

No firmware, test, `platformio.ini`, `justfile`, README, or git edit. No `just test` and no build. `include/credentials.h` not opened.

No measured Nagle delay, send duration, or stack use. None are claimed.

Socket facts are from the installed `framework-arduinoespressif32` 3.20016.0, not from a fresh `pio pkg` resolve. Risk: if the build uses a different core, re-read `setTimeout`, `connect`, and `write` there before the slide. The slide is still the right shape wherever `setsockopt` runs only on a live descriptor.

CC-1 changes live `TCP_NODELAY` from unset to set. That is intended by the existing call, and it is still a behavior change. Do not treat the slide as comment-only.

# Review: whole tree of main, stated baseline 71e0ef4

Not a pull request. No diff filter. No merge vote. SHA was not re-read from git.

## Files opened

Firmware, full file, line count is the last line read. Counts match the stated baseline.

- `include/AppConfig.h` (251)
- `include/CameraFrame.h` (66)
- `include/CameraManager.h` (13)
- `include/CameraPins.h` (24)
- `include/LatestFrameSlot.h` (25)
- `include/SerialLog.h` (17)
- `include/TcpFrameSender.h` (41)
- `src/CameraManager.cpp` (96)
- `src/LatestFrameSlot.cpp` (73)
- `src/SerialLog.cpp` (104)
- `src/TcpFrameSender.cpp` (199)
- `src/main.cpp` (167)
- `lib/frame_protocol/src/FrameProtocol.h` (33)
- `lib/frame_protocol/library.json`
- `lib/log_level/src/LogLevel.h` (28)
- `lib/log_level/library.json`
- `lib/timing/src/Timing.h` (48)
- `lib/timing/library.json`
- `test/test_frame_protocol/test_frame_protocol.cpp` (172)
- `test/test_log_level/test_log_level.cpp` (68)
- `test/test_timing/test_timing.cpp` (98)
- `platformio.ini` (36)
- `justfile` (76)
- `README.md` (100)
- `boards/goouuu_esp32_s3_cam.json` (55)
- `include/README`, `lib/README`, `test/README` (PlatformIO boilerplate)
- `.gitignore` (6). `include/credentials.h` is line 6. That file was not opened.

Dependency files, partial, because a firmware claim pointed at them.

- `~/.platformio/platforms/espressif32/platform.json` (version 6.7.0, framework `~3.20016.0`)
- `~/.platformio/packages/framework-arduinoespressif32/package.json` (version `3.20016.0`)
- `WiFiClient.h` lines 70-99, `WiFiClient.cpp` lines 20-30, 210-295, 325-340, 358-443
- `HWCDC.h` lines 90-116, `HWCDC.cpp` lines 1-120 and 333-479
- `USBCDC.cpp` lines 340-419 (wrong Serial for this board; not used below)
- `Print.cpp` lines 40-75
- `freertos/task.h` lines 980-1039
- esp32-camera tag v2.0.4 `driver/cam_hal.c` and `driver/esp_camera.c` (fetched; line hits re-checked)
- same repo tag v2.0.15 `cam_hal.c` (psram_mode and `cam_take` recursion only)
- same repo `master` `cam_hal.c` (queue-length formula only)

`src/` search: `esp_camera_fb_return` is only `include/CameraFrame.h:59`. `esp_camera_fb_get` is only `src/CameraManager.cpp:93`.

Not checked, and the risk. `git rev-parse` was not run, so 71e0ef4 is the caller's baseline, not a hash this note verified. `pio test`, `pio check`, `pio run`, flash, and the serial monitor were not run. `.pio/` is absent, so the resolved `esp32-camera` tarball was not on disk. Driver cites are GitHub tags, and `^2.0.4` can still move inside 2.0.x. `tasks.c` for `xTaskDelayUntil` is not in the SDK tree that was searched. No frame was timed. No millisecond cost was invented. `tasks/review-notes/*.md` was not read as a spec.

## Skill verdict

`code-review` applies to the evidence rule and the severity scale. It does not apply as a PR workflow. There is no `gh` review, no "only lines in the diff" filter, and no approve/request-changes vote. `references/review-dimensions.md` asks for confidence scores. This note has none. The request forbade scores.

`code-review-and-quality` applies. The five axes are the checklist. A presumptive blocker is only a change that would add a god file or a one-implementation interface. Those show up as rejected splits, not as defects in the tree. `references/language-checks.md` has no C++ table. The always-flag list was applied. Global logger state and repeated log wrappers are on that list and are rejected below because they have no failure path.

Axes, after the files above:

- Correctness: CR-1, CR-2, CR-4.
- Readability: the false comments travel with CR-1. No separate style finding.
- Architecture: CR-1 is the pool versus the pipeline. File splits do not fix it.
- Security: no finding. Raw TCP is the written protocol. The password is not logged.
- Performance: CR-1 and CR-2 are stalls on the capture and send path. No measured rate.

## Findings

### CR-1

- id: CR-1
- severity: Major
- smell or rule name: broken resource invariant (McConnell: the assertion documents the wrong assumption)
- file:line: `include/AppConfig.h:136`
- trigger: PSRAM is present, so `fb_count` is 2 (`src/CameraManager.cpp:34` and `:35`, `CAMERA_GRAB_LATEST`). The sender is inside `sendFrame` and therefore holds one `CameraFrame` (`src/main.cpp:115` through `:123`). The camera task has already `put` the next frame, so the slot holds the other (`src/LatestFrameSlot.cpp:33` through `:36`, then `src/main.cpp:89`).
- impact: esp32-camera keeps a buffer only while `frames[x].en` is 1. `cam_give` is what sets that flag (`v2.0.4` `driver/cam_hal.c:500` and `:504`). With both buffers checked out, `cam_get_next_frame` returns false (`cam_hal.c:76` through `:86`) and `cam_start_frame` fails (`cam_hal.c:101`). The camera task then sets `CAM_STATE_IDLE` (`cam_hal.c:218` and `:219`). No newer frame is captured for `LatestFrameSlot` to drop. `esp_camera_fb_get` does not block forever on this driver. v2.0.4 waits `FB_GET_TIMEOUT` and then returns NULL (`driver/esp_camera.c:359` and `:366`). `cameraTask` counts that as `Camera capture failed` (`src/main.cpp:79` through `:85`). The warning at `src/TcpFrameSender.cpp:94` through `:97` says stale frames will be dropped. On this path they are not, because capture has stopped. The same queue formula is still on `master` at `cam_hal.c:636` through `:638`: for `CAMERA_GRAB_LATEST` and `fb_count > 1`, the driver queue length is `fb_count - 1`, so one buffer is the DMA frame. Two app holders plus that DMA frame need 3.
- evidence quote: `constexpr size_t CAMERA_FB_COUNT = 2;` and `static_assert(CAMERA_FB_COUNT >= 2,` (`include/AppConfig.h:136` and `:137`). The comment above it says one buffer is outside the driver until send completes (`include/AppConfig.h:129` through `:133`). README repeats that (`README.md:27`). `include/CameraFrame.h:13` says `esp_camera_fb_get()` blocks forever. The v2.0.4 get path returns NULL after the timeout above.
- smallest fix: set `CAMERA_FB_COUNT` to 3 and make the assert `>= 3`, with the message naming the three holders (slot, in-flight send, DMA). Leave `CAMERA_FB_COUNT_NO_PSRAM` at 1.
- maintenance cost: the next edit that "saves PSRAM" by putting the count back to 2 restores a pipeline that cannot drop stale frames while a send is in progress. The comment, the assert, and `README.md:27` will keep teaching the wrong pool size.
- behavior that must stay: one slot, drop the previous frame, no queue (`include/LatestFrameSlot.h:15` and `:16`). `CameraFrame` stays the only `esp_camera_fb_return` (`include/CameraFrame.h:59`). No raw-pointer escape (`include/CameraFrame.h:16` through `:18`). The 20-byte JPGD prefix stays. No-PSRAM stays one buffer (`include/AppConfig.h:145` through `:149`).
- one Fowler or McConnell treatment: McConnell, put the real assumption in the assertion. Not Fowler Extract Class. A buffer-pool type would be a one-implementation interface.
- destination files: `include/AppConfig.h` (constant, assert, comment at 129-139). `README.md` sentence at 27. `include/CameraFrame.h:13` (delete "blocks forever"; the driver returns NULL after `FB_GET_TIMEOUT`). `src/TcpFrameSender.cpp:95` only if the warning stays false after the count change. It becomes true once a third buffer lets `put` drop.
- characterization test to add before the move: none in `test/`. `platformio.ini:33` sets `test_build_src = false`, and `AppConfig.h` includes Arduino. Do not add a host double of the driver. The pin that exists today is the assert text at `include/AppConfig.h:137` through `:139`. Change that assert with the constant. Stop without a new test file.
- stop condition: PSRAM count asserts `>= 3`. No-PSRAM constant is still 1. No new type. `cam_hal` is not forked.

### CR-2

- id: CR-2
- severity: Major
- smell or rule name: timeout checked beside the blocking call, not around it (McConnell barricade)
- file:line: `src/TcpFrameSender.cpp:177`
- trigger: `sendAll` calls `client_.write` for up to 4096 bytes (`src/TcpFrameSender.cpp:9` and `:175` through `:177`) while the caller still owns the frame (`src/main.cpp:123`). In the installed core, `WiFiClient::write` loops on `select` with `WIFI_CLIENT_SELECT_TIMEOUT_US` of 1000000 and `WIFI_CLIENT_MAX_WRITE_RETRY` of 10 (`WiFiClient.cpp:27`, `:28`, `:401` through `:409`). Any `send` that returns `> 0` sets `retry` back to `WIFI_CLIENT_MAX_WRITE_RETRY` (`WiFiClient.cpp:416` through `:425`). A peer that keeps accepting bytes never exhausts that budget, so `write` does not return, and the `millis` test at `src/TcpFrameSender.cpp:170` does not run. A second path in the same function: `select < 0` returns 0 (`WiFiClient.cpp:411` and `:412`) and drops `totalBytesSent`. `sendAll` treats 0 as no progress (`src/TcpFrameSender.cpp:178` through `:180`) and writes the same offset again.
- impact: `SEND_TIMEOUT_MS` does not cap a send that still makes progress. The frame stays checked out for the whole `write`. With CR-1's pool of 2, capture stays idle for that same stretch. After a `select` error mid-write, the next `write` can repeat bytes already handed to TCP, then `disconnect` (`src/TcpFrameSender.cpp:70` through `:74`) closes the socket on a corrupted prefix. `setTimeout` does not close this hole. `WiFiClient::write` never reads `SO_SNDTIMEO`. Moving `setTimeout` onto a live socket (CR-3) still leaves this loop.
- evidence quote: `if (millis() - startedAt > app_config::SEND_TIMEOUT_MS)` then later `const size_t written = client_.write(data + sent, chunkLen);` (`src/TcpFrameSender.cpp:170` and `:177`). `AppConfig.h:188` through `:193` says that constant caps how long one frame send may block. The core comment it cites is real (`WiFiClient.cpp:325` multiplies seconds by 1000) and is not what `write` waits on.
- smallest fix: in `sendAll` only, one non-blocking `send(client_.fd(), ..., MSG_DONTWAIT)` per loop pass (`WiFiClient.h:87` is public). Advance `sent` only by the positive count `send` returns. On `EAGAIN` / `EWOULDBLOCK`, keep the 5 ms delay and re-check `millis`. On any other error, return false. Do not add a `Client` interface.
- maintenance cost: a later cleanup that deletes the `millis` test because `setTimeout` "already handles it" removes the only deadline this file can enforce. The retry-reset in the core is invisible from here.
- behavior that must stay: header then camera id then payload, 20 bytes before the JPEG (`lib/frame_protocol/src/FrameProtocol.h:8` through `:10`, `test/test_frame_protocol/test_frame_protocol.cpp:141` through `:154`). Failure still `disconnect`s before the next header (`src/TcpFrameSender.cpp:72` through `:74`). Sequence still increments once per attempt (`src/TcpFrameSender.cpp:56`). The frame is still released by the `CameraFrame` destructor, not by `sendAll`.
- one Fowler or McConnell treatment: McConnell, put the barricade on the call that blocks. Fowler Extract Method only if the new function stays a private loop in `TcpFrameSender.cpp`. Not a virtual writer.
- destination files: `src/TcpFrameSender.cpp` (`sendAll`). `include/AppConfig.h:188` through `:198` so the comment stops saying `setTimeout` is the cap. The whole-second `static_assert` stays; CR-3 still needs seconds once `setTimeout` runs on a live socket.
- characterization test to add before the move: do not add a unity test that links `WiFiClient`. Native tests do not compile `src/` (`platformio.ini:33`). A fake client type is the one-implementation interface this review will not add. Before editing, the pin is the current loop: 0 does not advance `sent`, and the deadline is between `write` calls (`src/TcpFrameSender.cpp:165` through `:186`).
- stop condition: a peer that accepts at least one byte whenever `send` is called cannot keep `sendAll` inside that call once `millis() - startedAt` passes `SEND_TIMEOUT_MS`. A 0 or a negative `send` does not move `sent`. No new type. `kSendChunkSize` can stay.

### CR-3

- id: CR-3
- severity: Minor
- smell or rule name: work done before its dependency exists (Fowler: Slide Statements)
- file:line: `src/TcpFrameSender.cpp:29`
- trigger: `begin` runs before any `connect` (`src/main.cpp:106`, then `ensureTcpConnected` at `src/TcpFrameSender.cpp:148`). `setNoDelay` calls `setsockopt` immediately (`WiFiClient.cpp:358` through `:361`). `fd()` is -1 until `connect` assigns it (`WiFiClient.cpp:290`). `setTimeout` stores `_timeout` and calls `setsockopt` only when `fd() >= 0`; otherwise it returns 0 (`WiFiClient.cpp:325` through `:340`).
- impact: `TCP_NODELAY` is never set. The `TCP_NODELAY` line inside `connect` is commented out (`WiFiClient.cpp:286`). Nagle stays on for the 16-byte header and the 4-byte camera id. No extra delay was measured; the defect is that the call does not stick. `setTimeout(SEND_TIMEOUT_MS / 1000)` also does not stick. The later `connect(..., TCP_CONNECT_TIMEOUT_MS)` assigns `_timeout = timeout_ms` (`WiFiClient.cpp:222`) and sets `SO_SNDTIMEO` from that connect timeval (`WiFiClient.cpp:240` and `:282`), which is 8000 ms (`include/AppConfig.h:186`), not `SEND_TIMEOUT_MS`. `write` ignores `SO_SNDTIMEO` anyway (CR-2). This finding is only "the options never reach the socket."
- evidence quote: `client_.setNoDelay(true);` and `client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000);` (`src/TcpFrameSender.cpp:29` and `:30`).
- smallest fix: move both calls to the success path of `ensureTcpConnected`, immediately after `connect` returns true. Call them on every successful connect. The socket is new each time. Delete them from `begin`.
- maintenance cost: `begin` reads as if Nagle is off and the send timeout is armed. The next change will trust that and delete the `millis` test. CR-2 says that test must stay until `write` is replaced.
- behavior that must stay: `WiFi.mode`, `setSleep(false)`, and `persistent(false)` stay in `begin` (`src/TcpFrameSender.cpp:26` through `:28`). The whole-second assert stays (`include/AppConfig.h:196` through `:198`). Reconnect backoff stays in `waitBackoff`.
- one Fowler or McConnell treatment: Fowler Slide Statements. McConnell: the barricade is the first point `fd()` is valid. One place, not both.
- destination files: `src/TcpFrameSender.cpp` only (`begin` and `ensureTcpConnected`).
- characterization test to add before the move: none. `getNoDelay` requires a live socket and is not host-testable. Do not wrap `WiFiClient`.
- stop condition: after a successful `connect`, `setNoDelay(true)` and `setTimeout(SEND_TIMEOUT_MS / 1000)` have run on that fd, and `begin` no longer calls either. CR-2's `millis` test is still in `sendAll`.

### CR-4

- id: CR-4
- severity: Minor
- smell or rule name: deadline miss falls through to the nominal pace (control flow)
- file:line: `src/main.cpp:99`
- trigger: `cameraTask` takes a frame on the success path after `esp_camera_fb_get` has already waited (CR-1, or any capture slower than `FRAME_INTERVAL_MS`). `lastWake` is not reset on that path. The failure path does reset it (`src/main.cpp:83` and `:84`). `vTaskDelayUntil` then uses the old wake time.
- impact: the header for `xTaskDelayUntil` says the task is not delayed when the next wake time is already in the past (`freertos/task.h:1000` and `:1001`). `vTaskDelayUntil` discards that return (`task.h:1036` through `:1038`). The wake time is defined as previous plus one increment (`task.h:990` through `:992`). `tasks.c` was not opened, so "one skipped delay per late period until `lastWake` catches the tick" is that header contract, not a line in the kernel. `AppConfig.h:17` through `:19` says a lower `TARGET_FPS` buys idle time. After a late success, those idle gaps are skipped until the phase catches up. No burst length was measured.
- evidence quote: `vTaskDelayUntil(&lastWake, pdMS_TO_TICKS(app_config::FRAME_INTERVAL_MS));` (`src/main.cpp:99`).
- smallest fix: call `xTaskDelayUntil` and, when it returns `pdFALSE`, set `lastWake = xTaskGetTickCount()` before the next capture. Same assignment the failure path already uses at `src/main.cpp:84`.
- maintenance cost: the failure path and the success path disagree about a late iteration. A reader who copies only line 99 will put the catch-up back.
- behavior that must stay: on time, the task still wakes on `FRAME_INTERVAL_MS`. The capture-failure delay stays `kCaptureRetryDelayMs` (`src/main.cpp:24` and `:83`). Sender pacing is not this timer. `TARGET_FPS` and `FRAME_INTERVAL_MS` stay in `include/AppConfig.h:164` and `:172`.
- one Fowler or McConnell treatment: McConnell, one guard for the late path, copied from the failure path that is already there. Not a new scheduler type.
- destination files: `src/main.cpp` (`cameraTask` only).
- characterization test to add before the move: none on the host. FreeRTOS is not in the native tests. The characterization is the existing reset at `src/main.cpp:84`, which is the behavior the late success path does not share.
- stop condition: a late successful capture sets `lastWake` to the current tick, and an on-time capture still passes `FRAME_INTERVAL_MS` into `xTaskDelayUntil`. Unverified until `tasks.c` is opened or a device log shows `stack_free` and the capture counter after a stalled get. Do not treat this note as that log.

## Non-findings

Splits considered and rejected. The line is why the split is bad.

1. Split `include/AppConfig.h`. Two reasons to change are real and different: site identity at `AppConfig.h:83` through `:99` (`WIFI_SSID`, host, port, `CAMERA_ID`) and sensor tuning at `AppConfig.h:122` through `:164`, plus task placement at `AppConfig.h:217` through `:249`. Rejected. This is one board and one image. Most of the 251 lines are the value guide. Three headers would not remove a bug. CR-1 is a constant change, not a new module. Not a god file: the behavior that uses these constants lives in `CameraManager.cpp`, `TcpFrameSender.cpp`, and `main.cpp`.

2. Split `src/TcpFrameSender.cpp` into WiFi, TCP, and frame types. `ensureWifiConnected` (`TcpFrameSender.cpp:110`) and `ensureTcpConnected` (`TcpFrameSender.cpp:140`) share one backoff (`TcpFrameSender.cpp:189` through `:198`). A connection interface would have one implementation. That is a presumptive blocker. Rejected. The file is 199 lines and one reason: keep a link and push one frame.

3. Split `src/main.cpp` so each task is its own translation unit. `cameraTask` (`main.cpp:68`) and `senderTask` (`main.cpp:103`) close over `latestFrame` and `sender` (`main.cpp:16` and `:17`). `setup` (`main.cpp:129`) is the composition root. A split adds parameters and no boundary.

4. Collapse `serial_log::error` / `warn` / `info` / `debug` (`src/SerialLog.cpp:72` through `:102`). Rejected. Each wrapper exists so the header can carry a `printf` format attribute (`include/SerialLog.h:12` through `:15`). A macro or one varargs function is how a bad format stops being a compile error. No failure path.

5. File-scope `currentLevel` (`src/SerialLog.cpp:9`). The always-flag list names global mutable state. Rejected as a defect. `begin` writes it before the tasks exist (`src/main.cpp:131` calls `serial_log::begin`). No later call to `setLevel` exists in `src/`. After that, the tasks only read.

6. Sequence numbers do not count slot drops. `sequence_++` is only in `sendFrame` (`src/TcpFrameSender.cpp:56`). `put` drops a frame with no sequence (`src/LatestFrameSlot.cpp:34` through `:40`). `README.md:78` says the sequence is useful for detecting dropped frames. That sentence over-claims slot drops. Sent frames stay contiguous, which matches `test_frame_protocol.cpp`. Do not move the increment. A README correction is not a code move and is not filed as a behavior bug.

7. Do not change the JPGD prefix. Magic `0x4A504744`, 16-byte header, 4-byte camera id (`lib/frame_protocol/src/FrameProtocol.h:8` through `:10`). The 20-byte layout is pinned (`test/test_frame_protocol/test_frame_protocol.cpp:141` through `:154`). `README.md:51` through `:65` matches those bytes.

8. Do not add a raw-pointer escape on `CameraFrame`. `include/CameraFrame.h:16` through `:18` forbids taking `camera_fb_t*` back out. The only `esp_camera_fb_return` is `include/CameraFrame.h:59`. `src/CameraManager.cpp:93` is the only `esp_camera_fb_get`. A second owner, or a copy, is the wedge the type exists to prevent.

9. Do not merge the locked swap in `put` and `takeLatest`. `put` moves the stale frame out and returns it to the driver after the unlock (`src/LatestFrameSlot.cpp:26` through `:36`). `takeLatest` returns the moved frame (`src/LatestFrameSlot.cpp:64` through `:70`). The empty-frame loop is the binary-semaphore race: a second `give` does not count, so a waiter can observe an empty slot and must wait again (`src/LatestFrameSlot.cpp:69` through `:71`). Not a lost frame. One helper would hide that.

10. Security, no code defect filed. Transport is raw TCP by spec (`README.md:47`). The device is the client. The password is passed to `WiFi.begin` (`src/TcpFrameSender.cpp:119`) and is not an argument to `serial_log`. Tracked fallbacks are the placeholders (`include/AppConfig.h:44` and `:51`). `include/credentials.h` is gitignored (`.gitignore:6`) and was not opened. `WiFi.persistent(false)` stays (`src/TcpFrameSender.cpp:28`). Adding TLS would be a new protocol, not a fix of this one.

11. Do not change `CAMERA_XCLK_FREQ_HZ` from 10000000 (`include/AppConfig.h:159`) to chase PSRAM DMA. In esp32-camera v2.0.4 and v2.0.15, `psram_mode` is true only when XCLK is 16000000 (`v2.0.4` `cam_hal.c:369` through `:371`). `fb_location` still selects PSRAM for the JPEG buffer; that branch is separate. No failed VGA capture was traced from the copy path. `master` no longer uses the 16 MHz test. `^2.0.4` does not select `master`. Unverified which 2.0.x a future `pio pkg install` would fetch. No lockfile in the repo.

12. Do not wrap `esp_camera_fb_get` because v2.0.4 `cam_take` recurses on `NO-EOI` (`cam_hal.c:485` through `:487`) and v2.0.15 still does (`cam_hal.c:507`). This image is VGA at quality 20 (`include/AppConfig.h:122` and `:127`). No device log shows `NO-EOI`. Unverified on hardware.

13. Do not merge the header write and the camera-id write to save packets. `setNoDelay` is supposed to disable Nagle and, until CR-3, does not. Two writes are the documented framing (`README.md:65`). No packet count was measured. Rejected as a performance change.

14. Do not raise `CAMERA_FB_COUNT_NO_PSRAM`. `include/AppConfig.h:145` through `:149` already says one buffer cannot overlap capture and send. That path never holds slot and sender at once, because the second `fb_get` cannot proceed until the first buffer is returned. CR-1 does not apply to it.

15. Log truncation is not an overflow. `vsnprintf` into 192 bytes, then `memcpy` of `"...[cut]"` including its NUL at `sizeof(message) - sizeof(marker)` (`src/SerialLog.cpp:36` through `:43`). The marker fits.

16. `WiFi.localIP().toString().c_str()` at `src/TcpFrameSender.cpp:132` through `:135` is not a dangling pointer. The temporary `String` lives until `serial_log::info` returns, and `logMessage` copies with `vsnprintf` (`src/SerialLog.cpp:37`) before that return. Same for `macAddress()`.

17. Do not treat USB serial as an unbounded spin. This board sets `ARDUINO_USB_MODE=1` and `ARDUINO_USB_CDC_ON_BOOT=1` (`boards/goouuu_esp32_s3_cam.json:14` and `:15`), so `Serial` is `HWCDC` (`HWCDC.h:110` through `:112`, `HWCDC.cpp:565`). `HWCDC::write` gives up by `tx_timeout_ms`, default 100 (`HWCDC.cpp:40` and `:398` through `:427`). The TinyUSB `USBCDC` loop was read and does not apply. Two tasks can log; each `printf` is one locked `write` (`Print.cpp:70`). Lines can wait on the lock. They were not shown to corrupt the FIFO.

18. `lib/frame_protocol`, `lib/timing`, and `lib/log_level` stay free of Arduino, FreeRTOS, and `esp_camera`. Confirmed by reading the three headers. Host tests cover byte layout, the 4x4 level table, interval wrap, and backoff saturation including the `0x40000000` doubling case (`test/test_timing/test_timing.cpp:74` through `:81`). No finding in those libraries.

19. `IntervalTimer` and `Backoff` are not moved into the firmware. `TcpFrameSender` and `cameraTask` already use them (`src/TcpFrameSender.cpp:16` and `:19`, `src/main.cpp:74`). A second clock type would be a one-implementation wrapper.

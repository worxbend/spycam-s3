Next action: do not add a load test, a profiler, or a split. This note is the review. Firmware was not edited.

# Files opened

Line counts are the last line read. Claimed counts that were checked: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. All seven match the file that was opened.

Skills, outside the repo:

- `/home/worxbend/.agents/skills/performance-engineering/SKILL.md` (351 lines)
- `/home/worxbend/.agents/skills/performance-engineering/references/testing-types.md` (429 lines)
- `/home/worxbend/.agents/skills/performance-optimization/SKILL.md` (483 lines)

Firmware and project files:

- `include/AppConfig.h` (251)
- `include/CameraFrame.h` (65)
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
- `lib/log_level/src/LogLevel.h` (28)
- `lib/timing/src/Timing.h` (49)
- `test/test_frame_protocol/test_frame_protocol.cpp` (172)
- `test/test_log_level/test_log_level.cpp` (68)
- `test/test_timing/test_timing.cpp` (98)
- `platformio.ini` (36)
- `justfile` (76)
- `README.md` (100)
- `boards/goouuu_esp32_s3_cam.json` (55)
- `.gitignore` (6)

Search, not a file open: `esp_camera_fb_return` is only `include/CameraFrame.h:59` in firmware. `xTaskCreatePinnedToCore` is only `src/main.cpp:43`. `getFreeHeap` and `getFreePsram` are only `src/main.cpp:62` and `src/main.cpp:64`. No `k6`, Locust, pprof, or py-spy string in the repo. `.github` does not exist.

Not opened: `include/credentials.h` (gitignored at `.gitignore:6`). `include/AppConfig.h:7-9` includes it only when present. `.pio` was not opened. FreeRTOS and esp_camera driver sources were not opened. `just size` was not run.

# Skill verdict (applies or does not, and why)

Applies as a capacity check on this one board. Does not apply as k6, Locust, py-spy, or pprof. Those four tools do not apply to this firmware. Neither do clinic.js, memory_profiler, a web p95 table, or a CI k6 gate.

`performance-engineering` is written for an HTTP service: virtual users, requests per second, and a host the tester may load. This tree is one ESP32-S3 camera client. `README.md:21-23` is camera task, then latest-frame slot, then TCP sender task. `README.md:47` says transport is a long-lived raw TCP connection with no HTTP. `platformio.ini:5-8` is `espressif32` and `framework = arduino`. `platformio.ini:31-36` native tests compile with `-std=gnu++11` and do not link the camera. `justfile:15-17` runs `pio test` on the host. There is no Python service to attach py-spy to, no Go process to attach pprof to, and no HTTP route for k6 or Locust. Do not install those tools for this repo. Do not add them to CI. There is no `.github` workflow to hang a gate on.

`performance-optimization` does not apply. It says measure before changing code. This note has no device timings. Do not change `TARGET_FPS`, frame size, JPEG quality, `fb_count`, chunk size, or Nagle from this review. The skill's web budgets (p95 under 200 ms, bundle sizes, Core Web Vitals) are for a browser and an API. They are not a camera SLO. The only latency compare in firmware is one send against the capture interval, quoted below. It is not a percentile.

The skill's server durations are not copied onto the board. Load "10-30 minutes", stress "until it breaks", and soak "hours to days" are web-test shapes. This note does not turn them into a required wall-clock time. The operator picks how long the board stays up. Pass and fail come from serial lines the firmware already prints.

Spike does not apply. There is one client, no second traffic source, and no autoscaler. Do not open extra sockets to `SERVER_HOST`.

`lib/frame_protocol/src/FrameProtocol.h`, `lib/timing/src/Timing.h`, and `lib/log_level/src/LogLevel.h` include only `stdint.h` or `stddef.h`. They stay free of Arduino, FreeRTOS, and `esp_camera`. Hardware stays in `include/` and `src/`.

## Constants to quote, not to invent past

Shipped pace and load, from `include/AppConfig.h`:

- `TARGET_FPS` is 5 (`include/AppConfig.h:164`).
- `FRAME_INTERVAL_MS` is `1000 / TARGET_FPS` (`include/AppConfig.h:172`). 5 divides 1000, so the paced interval is 200 ms. That is the constant, not a measured capture time and not a measured send time. `include/AppConfig.h:166-171` says only exact divisors of 1000 hit the requested rate. Do not quote the comment's 12 fps / 83 ms example as this board's setting.
- `CAMERA_FRAME_SIZE` is `FRAMESIZE_VGA` (`include/AppConfig.h:122`). `CAMERA_JPEG_QUALITY` is 20 (`include/AppConfig.h:127`). `CAMERA_XCLK_FREQ_HZ` is 10000000 (`include/AppConfig.h:159`).
- `CAMERA_FB_COUNT` is 2, and the static assert requires at least 2 (`include/AppConfig.h:136-139`). `CAMERA_FB_COUNT_NO_PSRAM` is 1 and `CAMERA_FRAME_SIZE_NO_PSRAM` is `FRAMESIZE_QVGA` (`include/AppConfig.h:143-149`).
- `STATUS_LOG_INTERVAL_MS` is 5000 (`include/AppConfig.h:112`). `LOG_LEVEL` is `Info` (`include/AppConfig.h:108`).
- `WIFI_CONNECT_TIMEOUT_MS` is 15000 (`include/AppConfig.h:182`). `TCP_CONNECT_TIMEOUT_MS` is 8000 (`include/AppConfig.h:186`). `SEND_TIMEOUT_MS` is 10000 (`include/AppConfig.h:194`).
- `RECONNECT_BACKOFF_MIN_MS` is 500 (`include/AppConfig.h:203`). `RECONNECT_BACKOFF_MAX_MS` is 30000 (`include/AppConfig.h:208`).
- `CAMERA_TASK_STACK_BYTES` is 6144 (`include/AppConfig.h:217`). `SENDER_TASK_STACK_BYTES` is 8192 (`include/AppConfig.h:223`). `CAMERA_TASK_PRIORITY` is 1 on core 1 (`include/AppConfig.h:230`, `include/AppConfig.h:245`). `SENDER_TASK_PRIORITY` is 2 on core 0 (`include/AppConfig.h:237`, `include/AppConfig.h:249`).
- `SERVER_HOST` is `"192.168.1.200"` and `SERVER_PORT` is 5000 (`include/AppConfig.h:91-95`).

Other literals on the path, not AppConfig:

- Capture failure waits `kCaptureRetryDelayMs` 250, then resets `lastWake` (`src/main.cpp:24`, `src/main.cpp:83-84`).
- Sender waits up to `kFrameWaitMs` 1000 for a frame (`src/main.cpp:26`, `src/main.cpp:115`). That wait is not the send budget.
- `loop()` waits `kIdleLoopDelayMs` 1000 (`src/main.cpp:27`, `src/main.cpp:166`). That is not the capture pace.
- WiFi connect polls with `vTaskDelay(pdMS_TO_TICKS(250))` (`src/TcpFrameSender.cpp:123`).
- A zero-length socket write waits `vTaskDelay(pdMS_TO_TICKS(5))` (`src/TcpFrameSender.cpp:179`).
- Send chunk size is `kSendChunkSize` 4096 (`src/TcpFrameSender.cpp:9`, `src/TcpFrameSender.cpp:176`).
- `client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000)` (`src/TcpFrameSender.cpp:30`). The constant is 10000, so the argument is 10. `include/AppConfig.h:188-193` says `WiFiClient::setTimeout` takes seconds on this core. Do not add a sub-second send SLO.
- Boot and fatal delays are 1000 ms (`src/main.cpp:20-22`). `SerialLog.cpp:58` delays 200 ms once at log start. Cold path.

Board file, not a runtime measurement: `f_cpu` is `"240000000L"` (`boards/goouuu_esp32_s3_cam.json:17`), flash `"16MB"` (`boards/goouuu_esp32_s3_cam.json:47`), `maximum_ram_size` 327680 (`boards/goouuu_esp32_s3_cam.json:48`), `BOARD_HAS_PSRAM` (`boards/goouuu_esp32_s3_cam.json:13`). `README.md:7` calls the part 16 MB flash and 8 MB OPI PSRAM. Runtime PSRAM size is whatever `ESP.getPsramSize()` prints. This note does not invent that number. `monitor_speed` is 115200 (`platformio.ini:11`), same as `SERIAL_BAUD` (`include/AppConfig.h:103`).

Do not add these literals into a recovery time. A failed link can spend a WiFi wait, a TCP wait, a send wait, and a backoff step. They are separate constants. This note does not sum them.

## Capture rate is not send rate

Capture count and send count are different counters.

`capturedFrames` increments only after `camera_manager::capture()` returns a frame (`src/main.cpp:78-88`). The next capture is paced by `vTaskDelayUntil` of `FRAME_INTERVAL_MS` (`src/main.cpp:99`). A failed capture does not use that pace. It logs `Camera capture failed`, waits 250 ms, resets `lastWake`, and does not reach the status line on that iteration (`src/main.cpp:79-85`).

`sentFrames_` increments only after the header, the camera id, and the payload all write (`src/TcpFrameSender.cpp:65-77`). `failedSends_` increments when that fails (`src/TcpFrameSender.cpp:70-74`). A frame can be captured, stored, and then dropped in `LatestFrameSlot::put` (`src/LatestFrameSlot.cpp:34-40`) without a send. `captured` minus `sent` is not the stale-drop count. An in-flight frame, a frame still in the slot, and a failed send also separate the two numbers.

The status lines make that split visible, on different tasks:

- Camera, after a successful capture, when `STATUS_LOG_INTERVAL_MS` is due: `Camera task: captured=%lu capture_failures=%lu stack_free=%u` (`src/main.cpp:93-96`).
- Sender, after a successful send, when the same interval is due: `Sender task: sent=%lu failed_sends=%lu last_seq=%lu wifi_rssi=%ld stack_free=%u` (`src/TcpFrameSender.cpp:86-91`).

If capture keeps failing, the camera summary does not refresh. The warn line is the signal. If sends keep failing, the sender summary does not refresh. `TCP send failed` (`src/TcpFrameSender.cpp:72`) and `Reconnect backoff %lums` (`src/TcpFrameSender.cpp:192`) are the signal.

Stale drops log only at debug: `Dropping stale frame before sender consumed it` (`src/LatestFrameSlot.cpp:39`). Shipped level is Info. `lib/log_level/src/LogLevel.h:23-26` prints a message only when its level is less than or equal to the configured level. Debug is above Info, so the drop line is off. There is no drop counter.

The slow-send warn is also not a rate. After a successful send it compares that one send's `millis()` span to `FRAME_INTERVAL_MS` (`src/TcpFrameSender.cpp:64-68`, `src/TcpFrameSender.cpp:94-97`): `Sender is slower than capture interval (%lums > %lums); stale frames will be dropped`. The numbers in that line are measured on the board at run time. This note does not predict them. A send under the interval can still leave drops if the sender spent the interval in reconnect. Those drops stay invisible at Info. Watch backoff lines, and watch `captured` and `sent` as two series.

`stack_free` is the raw `uxTaskGetStackHighWaterMark` value (`src/main.cpp:96`, `src/TcpFrameSender.cpp:91`). `include/AppConfig.h:213-222` says the create-task sizes are bytes and says to change them only after reading `stack_free`. This note does not convert the printed mark into bytes. FreeRTOS headers were not opened.

Heap and PSRAM are printed once, at boot: `Memory: heap_free=%lu/%lu psram_free=%lu/%lu` (`src/main.cpp:61-65`). They are not on the 5000 ms line. A soak cannot see a heap trend from the periodic log.

`fb_count` is logged at init: `Camera %s: frame_size=%d quality=%d fb_count=%d psram=%s` (`src/CameraManager.cpp:44-49`), with `grab_mode = CAMERA_GRAB_LATEST` and PSRAM versus DRAM chosen from `psramFound()` (`src/CameraManager.cpp:32-36`). Record that line. If it says `psram=no`, `include/AppConfig.h:145-148` says capture and send cannot overlap and the rate is bounded by send time, not by `TARGET_FPS`. The board file defines `BOARD_HAS_PSRAM`. The branch that matters is the runtime log.

## Bench the operator runs on their own board

Do not aim k6, Locust, or any other generator at `192.168.1.200` or at any other host. Do not add a second client. The only traffic is this firmware's own TCP send. The operator runs it on their own board. The TCP peer must be a receiver they own. If they do not own `SERVER_HOST`, they stop. This review does not start a run.

`just test` does not substitute. `test/test_timing/test_timing.cpp:48-58` pins backoff for inputs 500 and 30000 at 500, 1000, 2000, 4000, 8000, 16000, then 30000. That is the host model of `timing::Backoff`. It is not a measured reconnect on the board. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` pins the 20-byte prefix. It is not a throughput test.

Load. Question: does the shipped config keep up with its own pace?

1. Flash the unchanged tree to the operator's board. Open the serial monitor at `SERIAL_BAUD`.
2. Confirm the camera line shows `fb_count=2` and `psram=yes` before treating VGA / `TARGET_FPS` 5 as the load. If PSRAM is absent, stop and read the no-PSRAM note above. Do not "fix" it by editing `CAMERA_FB_COUNT`.
3. Leave `LOG_LEVEL` at Info. Leave `TARGET_FPS`, frame size, quality, and `fb_count` as shipped.
4. Watch more than one camera status line and more than one sender status line. The gate is `STATUS_LOG_INTERVAL_MS` (5000). Do not convert two lines into a frames-per-second number beyond subtracting the counters and dividing by the operator's own clock. This note does not do that division.
5. Pass, using only printed signals: no slow-send warn, `capture_failures` flat, `failed_sends` flat, no reconnect-backoff line, no reboot. `captured` and `sent` may both rise and still differ. Do not fail the run because they differ. Do not apply a 0.1% error rate. That figure is from the web load-test writeup, not from this firmware.
6. Record boot `heap_free` / `psram_free` and both `stack_free` values. Do not resize stacks from one sample.

Stress. Question: what fails first when the camera workload grows? Still one board, still the operator's receiver.

1. Raise load only in the reverse of the throttle list at `include/AppConfig.h:17-30`. That list says to lower `TARGET_FPS` first, then frame size, then raise the JPEG quality number (a larger quality number is smaller frames). Stress steps the other way: higher `TARGET_FPS` (stay at or below 1000, `include/AppConfig.h:174-178`, or `FRAME_INTERVAL_MS` becomes 0 and `vTaskDelayUntil` spins), or a larger `FRAMESIZE_*` from the list at `include/AppConfig.h:114-122`, or a smaller `CAMERA_JPEG_QUALITY`.
2. Do not drop `CAMERA_FB_COUNT` below 2. The same comment forbids that as a load tactic.
3. Reflash the operator's board after each step. Do not point a generator at the receiver to simulate the step.
4. Stop at the first of: the slow-send warn (the board's elapsed versus the current `FRAME_INTERVAL_MS`), `capture_failures` climbing, a reconnect-backoff line, or a restart. The failure mode is already the slot drop plus backoff, not a crash handler this note should add.
5. Back off with the throttle list, step 1 first. Do not add frame buffers to hide the stall.

Soak. Question: do stack, reconnect, and the two counters stay boring while the shipped config runs?

1. Same binary as load. Shipped constants. Info, not Debug, unless the operator accepts that debug logs every stale drop and every successful send (`src/TcpFrameSender.cpp:79-83`) and that the extra serial sits on those paths.
2. Watch `stack_free` on later status lines against the earlier ones. A steady march downward is the stack signal the log can show. This note sets no numeric floor.
3. Do not claim heap or PSRAM is stable. The periodic log does not print them. One boot line cannot show a leak. Do not add `getFreeHeap` inside `sendAll`.
4. Watch `failed_sends`, backoff lines, and that `sent` still advances after a long run. One `WiFiClient` is stopped in `disconnect` (`src/TcpFrameSender.cpp:103-108`) and again before a new TCP connect (`src/TcpFrameSender.cpp:146`). There is no pool to graph.
5. Keep `captured` and `sent` separate. Debug is the only stale-drop text. Do not subtract the counters and name the gap "drops".

What a later change must not do after this bench: add a metrics task, a second queue, or a per-chunk log. If a real stall shows up in the slow-send warn, the handoff is `performance-optimization`, and only for that measured line. Re-check on the same board. Do not open a host test.

# Findings

None. Empty after the file list above. No move. No id, severity, treatment, or destination file. No characterization test, because there is no move. No stop condition, because there is no move.

Hot path and cold policy do share `src/main.cpp` and `src/TcpFrameSender.cpp`. The lines in Non-findings are why a split is worse than the mix. `include/AppConfig.h` is cold policy only. It is over 200 lines and still one reason to change: the deploy-time constants for this one board.

# Non-findings

Splits considered and rejected. The line cited is what makes the split a bad split.

1. Split `include/AppConfig.h` into a pace file, a radio file, and a task file. Rejected. `include/AppConfig.h:17-30` is one throttle order: `TARGET_FPS`, then `CAMERA_FRAME_SIZE`, then `CAMERA_JPEG_QUALITY`, and not `CAMERA_FB_COUNT`, and `CAMERA_XCLK_FREQ_HZ` last. `include/AppConfig.h:172` is `FRAME_INTERVAL_MS = 1000 / TARGET_FPS` in that same file, with the asserts at `include/AppConfig.h:174-178`. The slow-send warn compares against that interval (`src/TcpFrameSender.cpp:94-97`). Cutting the header would split the only load policy. Behavior that must stay: one config translation unit, `CAMERA_FB_COUNT >= 2` on PSRAM. No Fowler move.

2. Extract WiFi, TCP, and backoff out of `TcpFrameSender` so `sendFrame` / `sendAll` are a pure hot path. Rejected. `src/TcpFrameSender.cpp:50-54` says the caller connects first and a frame is never held across a reconnect. `src/main.cpp:110-123` is that caller: `ensureConnected`, then `takeLatest`, then `sendFrame`, and the `CameraFrame` dies at the end of the iteration. `src/TcpFrameSender.cpp:78` resets backoff only after a full send. The hot success path and the cold retry path are one rule. Fowler Extract Class would put "do not hold a frame across reconnect" on a new boundary. `TcpFrameSender.cpp` is 199 lines. Two texts live there (socket write, and link retry). They are not unrelated. The write path is wrong without the retry rule.

3. Move `cameraTask` and `senderTask` out of `src/main.cpp` so `setup` is the only cold policy. Rejected. `src/main.cpp:93-96` logs `stack_free` on the capture loop, and `include/AppConfig.h:215-216` says to change `CAMERA_TASK_STACK_BYTES` only after that measurement. `src/main.cpp:99` is the pace. `src/main.cpp:141-160` creates the slot and pins the tasks to the cores and priorities in `include/AppConfig.h:230-249`. A second file would be a second composition root for the same two tasks. The file is 167 lines. Boot versus loop is one program entry, not two bounded contexts.

4. Turn `LatestFrameSlot` into a queue, or move the stale-drop log out so `put` is only the swap. Rejected. `include/LatestFrameSlot.h:15-16` says the slot holds one frame and drops the previous one, never a queue. `src/LatestFrameSlot.cpp:26-36` keeps the mutex to two pointer moves and returns the driver buffer after the unlock, when `staleFrame` dies. `include/CameraFrame.h:11-14` says one unreturned buffer wedges `esp_camera_fb_get` forever. A queue would hold buffers the driver cannot refill. The debug line at `src/LatestFrameSlot.cpp:38-40` is inside that scope so it runs only when a frame was actually dropped, still outside the mutex. No measured cost says to move it. There is no raw-pointer escape to add. `include/CameraFrame.h:59` stays the only `esp_camera_fb_return`.

5. Move `kSendChunkSize` or the 5 ms zero-write delay into `AppConfig` or a new pacing module. Rejected. `src/TcpFrameSender.cpp:160-186` is the only user. `include/AppConfig.h:17-30` does not list chunk size or that delay as operator knobs. A new module would be a second send policy next to the 20-byte prefix. Behavior that must stay: header, then camera id, then payload (`src/TcpFrameSender.cpp:65-67`), chunked at 4096, timeout compare `millis() - startedAt > SEND_TIMEOUT_MS` (`src/TcpFrameSender.cpp:170`).

6. "Optimize" `frame_protocol` or fold it back into the sender. Rejected. It is already the hot-path encoder and it is already free of Arduino. `lib/frame_protocol/src/FrameProtocol.h:8-9` is magic `0x4A504744`, header 16 bytes, camera id 4 bytes. `README.md:51-62` is the 20-byte big-endian prefix. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` pins the concatenation. Do not change it. Do not add a second encoder.

7. Add a metrics task, a repository, or a per-frame heap read so soak looks like the skill's memory chart. Rejected. Heap is already one boot log (`src/main.cpp:61-65`). Stack is already on the 5000 ms status lines. Putting `getFreeHeap` in `sendAll` would put a cold sample on the chunk loop. A new task would be a second service on one board. Counters that exist stay where they are: `capturedFrames` in `cameraTask`, `sentFrames_` on the sender. Do not subtract them in a new type.

8. Raise `CAMERA_FB_COUNT` or clear `CAMERA_GRAB_LATEST` to raise throughput. Rejected. No stall was measured. `src/CameraManager.cpp:35` sets `CAMERA_GRAB_LATEST`. `include/AppConfig.h:129-139` says the driver needs two buffers because a frame sits outside the camera task until send returns, and says to cut load with FPS, size, or quality instead. `include/CameraFrame.h:11-12` states the driver lends out `CAMERA_FB_COUNT` buffers. Changing grab mode without a bench would change which buffer is dropped inside the driver versus in the slot. Both drops stay. Do not merge them.

9. Treat `loop()` as the hot path and move `FRAME_INTERVAL_MS` there. Rejected. `src/main.cpp:164-167` only delays `kIdleLoopDelayMs` (1000). Capture pace is `src/main.cpp:99`. Sender blocking is `src/main.cpp:108-123`. Moving pace into `loop()` would fight `vTaskDelayUntil` on the camera task.

10. Add a host load test under `test/` or a k6 script aimed at `SERVER_PORT`. Rejected. `platformio.ini:31-36` cannot open the camera or WiFi. `include/AppConfig.h:91-95` is the operator's receiver, not a public target. The skill says not to load a host the operator does not own, and not to load a third party. The bench section above is the operator, the board, and the serial port. No destination file.

Wire format that must stay, and that none of the rejected splits may touch: `lib/frame_protocol/src/FrameProtocol.h:8-9` and the 20-byte prefix in `README.md:51-62`. `CameraFrame` stays the only owner that calls `esp_camera_fb_return`.

Skipped: no PlatformIO build, no flash, no serial capture, no read of `include/credentials.h`, no FreeRTOS header to convert `stack_free`, no esp_camera source for `CAMERA_GRAB_LATEST` timing. Risk: `stack_free` may not be bytes; do not resize `CAMERA_TASK_STACK_BYTES` or `SENDER_TASK_STACK_BYTES` from the printed number until the unit is checked on a header this note did not open. Risk: the shipped 200 ms pace may or may not be faster than a send; only the board's slow-send line can say, and this note does not claim that line appears.

Next action: leave the firmware unchanged. Run a bench only on your own board, and only if you own the receiver.

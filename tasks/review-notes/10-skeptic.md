Next action: do not split a file. Two findings stay. Both live in the sender.

# Keep

## CC-1

- id: CC-1
- file:line: `src/TcpFrameSender.cpp:29`
- why: `begin` calls `client_.setNoDelay(true)` and `client_.setTimeout(SEND_TIMEOUT_MS / 1000)` at `src/TcpFrameSender.cpp:29-30`. `senderTask` runs that `begin` at `src/main.cpp:106`, before `connect` at `src/TcpFrameSender.cpp:148`. Installed `WiFiClient::setNoDelay` (`WiFiClient.cpp:358-361`) calls `setsockopt` on `fd()` and stores nothing. `fd()` is -1 while `clientSocketHandle` is null (`WiFiClient.cpp:611-614`). `connect` does not apply `TCP_NODELAY`; that `setsockopt` is commented out (`WiFiClient.cpp:286`). `setTimeout` (`WiFiClient.cpp:325-340`) calls `setsockopt` only when `fd() >= 0`, otherwise returns 0, and `begin` ignores the return. The three-argument `connect` then sets `_timeout` from its own argument (`WiFiClient.cpp:222`) and sets `SO_SNDTIMEO` from that timeval (`WiFiClient.cpp:240-241` and `WiFiClient.cpp:282`). The argument is `TCP_CONNECT_TIMEOUT_MS` (8000 at `include/AppConfig.h:186`), not `SEND_TIMEOUT_MS`. `include/AppConfig.h:188-193` says the `setTimeout` call is what caps a frame send. It never configures the socket that carries frames. Nagle stays on for the 16-byte header and the 4-byte camera id. The comment invites a later edit to delete the only deadline this file enforces, the `millis` test at `src/TcpFrameSender.cpp:170`. `WiFiClient::write` does not read `SO_SNDTIMEO` (`WiFiClient.cpp:389-442`). No new type. Do not pass `SEND_TIMEOUT_MS` as the `connect` timeout.

## CR-2

- id: CR-2
- file:line: `src/TcpFrameSender.cpp:177`
- why: The `millis` test at `src/TcpFrameSender.cpp:170` runs before `client_.write`, not around it. `include/AppConfig.h:188-189` says `SEND_TIMEOUT_MS` caps how long one frame send may block. Installed `WiFiClient::write` (`WiFiClient.cpp:401-425`) waits in `select` for `WIFI_CLIENT_SELECT_TIMEOUT_US` (1000000 at `WiFiClient.cpp:28`) and, on every `send` that returns greater than 0, sets `retry` back to `WIFI_CLIENT_MAX_WRITE_RETRY` (10 at `WiFiClient.cpp:27` and `WiFiClient.cpp:425`). A peer that keeps accepting bytes never lets that call return, so the `millis` test does not run. `senderTask` still holds the `CameraFrame` until the iteration ends (`src/main.cpp:121-123`). `include/AppConfig.h:129-133` says that held buffer is why `CAMERA_FB_COUNT` is 2. A `write` that does not return uses up that overlap. Same call, second cost: `select` less than 0 returns 0 and drops `totalBytesSent` (`WiFiClient.cpp:411-412`). `sendAll` treats 0 as no progress and writes the same offset again (`src/TcpFrameSender.cpp:178-180`). The receiver does not resync on a bad magic (`test/test_frame_protocol/test_frame_protocol.cpp:20-22`). Do not add a `Client` port or a base class. One `WiFiClient` already exists (`include/TcpFrameSender.h:35`). CC-1 does not close this hole. `write` still ignores `SO_SNDTIMEO` after the options move.

# Drop

## CC-2

- id: CC-2
- why: `README.md:41` says two directories under `lib/`. The tree has three. Each `library.json` already states the freestanding rule, including `lib/log_level/library.json` line 4. `lib/log_level/src/LogLevel.h:19-22` states it again. A wrong count does not drop `just test` and does not put Arduino into a header. The supposed cost is a later edit that ignores the manifest. That is not a present defect.

## CR-1

- id: CR-1
- why: The fix changes `CAMERA_FB_COUNT` from 2 to 3 and the assert from `>= 2` to `>= 3` at `include/AppConfig.h:136-139`. This review does not move the `fb_count` minimum. The DMA-queue claim cites `cam_hal.c` tags that are not in this tree and were not opened. The installed header that was opened says `CAMERA_GRAB_LATEST` keeps the last `fb_count` frames (`esp_camera.h:90`). That matches the hold already described at `include/AppConfig.h:129-133`. It does not show a third holder. `esp_camera.h:206-210` also does not say `esp_camera_fb_get` blocks forever, so the comment edit at `include/CameraFrame.h:13` is not established either.

## CR-3

- id: CR-3
- why: Same two calls as CC-1, `src/TcpFrameSender.cpp:29-30`, and the same missing `fd` until `connect` returns. Not a second cost. Kept once under CC-1. Filing it again would schedule the same slide twice.

## CR-4

- id: CR-4
- why: `vTaskDelayUntil` at `src/main.cpp:99` is the periodic timer `include/AppConfig.h:228-229` asks for. `task.h:971-997` says that call exists to hold a fixed period, and the wake time is the previous wake plus one increment. `task.h:999-1001` says the task is not delayed when that time is already in the past. `vTaskDelayUntil` discards the `pdFALSE` return (`task.h:1036-1038`). The failure path resets `lastWake` only after `kCaptureRetryDelayMs` (`src/main.cpp:83-84`). Resetting it on a late success would drop the fixed period. No burst length was measured. `tasks.c` was not opened. The cited lines are the delay-until contract, not a broken deadline.

## SEC-1

- id: SEC-1
- why: `src/TcpFrameSender.cpp:148` is the outbound connect the protocol specifies. `README.md:47` requires a long-lived raw TCP stream and forbids HTTP. The finding names no destination file and says the 20-byte prefix must stay. Cleartext JPEG on that socket is the written transport, not a defect this review can repair. Adding TLS, HTTP, or a second service would be a new protocol.

## SEC-2

- id: SEC-2
- why: `platformio.ini:29` is `espressif/esp32-camera@^2.0.4`. The caret can select a later 2.x. No lockfile is in the tree, `.pio` was not opened, and no resolved camera version was read. The note itself forbids inventing that version. No opened file shows two builds linked different camera code. A pin with no version to write is not a present failure of this image. `platformio.ini:6` already pins the platform exactly. That does not create a camera defect in the sources opened here.

# Split

Largest split that is still justified: none.

Smallest file set for that split: none.

`include/AppConfig.h` is 251 lines. The two reasons people name are real text and still one change: where this board connects (`include/AppConfig.h:81-95`) and how hard this sensor runs (`include/AppConfig.h:122-172`). `FRAME_INTERVAL_MS` at `include/AppConfig.h:172` is both the camera pace (`src/main.cpp:99`) and the slow-send compare (`src/TcpFrameSender.cpp:94`). `include/AppConfig.h:129-133` ties `CAMERA_FB_COUNT` to the buffer the sender holds. `include/AppConfig.h:239-241` ties the two task priorities together. One reason to change: the operating point of this one image. Not a god file. Do not cut it.

`src/TcpFrameSender.cpp` is 199 lines. WiFi join (`src/TcpFrameSender.cpp:110-138`) and the JPGD writes (`src/TcpFrameSender.cpp:56-67`) share one recovery path. `ensureWifiConnected` calls `disconnect` at `src/TcpFrameSender.cpp:116`. One `backoff_` resets on WiFi success (`src/TcpFrameSender.cpp:136`), TCP success (`src/TcpFrameSender.cpp:156`), and a full send (`src/TcpFrameSender.cpp:78`). One reason to change: keep the link and push one frame. A send port would have one implementation. Do not extract one.

`src/main.cpp` is 167 lines. `cameraTask` and `senderTask` both close over `latestFrame` and `sender` (`src/main.cpp:16-17`). The order that must stay is connect, then take, then send (`src/main.cpp:110-123`). A second task file is a second composition root, not a second actor.

`src/CameraManager.cpp` is 96 lines and only fills one `camera_config_t` (`src/CameraManager.cpp:9-37`) and returns `CameraFrame(esp_camera_fb_get())` (`src/CameraManager.cpp:91-94`). Do not split it.

Do not move JPGD field order, pin numbers, the `fb_count` minimum, or `CameraFrame` ownership. The only `esp_camera_fb_return` is `include/CameraFrame.h:59`. The prefix stays magic `0x4A504744`, 16-byte header, 4-byte camera id (`lib/frame_protocol/src/FrameProtocol.h:8-10`), pinned as 20 bytes at `test/test_frame_protocol/test_frame_protocol.cpp:141-154`.

The kept work is not a split. It stays in `src/TcpFrameSender.cpp`, plus the false cap sentence at `include/AppConfig.h:188-193`.

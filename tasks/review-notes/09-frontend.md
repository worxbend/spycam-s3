Next action: do not add a page, a dashboard, or a component. This note is the review. Firmware was not edited.

# Files opened

Line counts are the last line read. Claimed counts that were checked: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. All six match the file that was opened.

Skills, outside the repo:

- `/home/worxbend/.agents/skills/frontend-ui-engineering/SKILL.md` (338 lines)
- `/home/worxbend/.agents/skills/frontend-design/SKILL.md` (70 lines)
- `/home/worxbend/.agents/skills/frontend-dev-guidelines/SKILL.md` (310 lines)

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

Search, not a file open: glob `*.{html,css,tsx,jsx,vue,svelte,js,ts}` over the repo returned no files. A content search for html, css, tsx, jsx, vue, svelte, react, mui, tanstack, WebServer, dashboard, and `index.html` hit only three documentation URLs, opened above. A second search for `esp_camera_fb_return`, `WebServer`, `HTTPClient`, `AsyncWebServer`, `WiFiServer`, `WIFI_AP`, websocket, and `<!DOCTYPE` hit two lines: `include/CameraFrame.h:59` and `README.md:47`. `package.json` is not in the repo.

Not opened: `include/credentials.h` (gitignored at `.gitignore:6`). `AppConfig.h:7-9` includes it only when present, and `AppConfig.h:37-63` copies `WIFI_SSID` and `WIFI_PASSWORD` then undefines those macros. No UI path there. `.pio` was not opened.

# Skill verdict (applies or does not, and why)

Does not apply. All three.

`frontend-ui-engineering` applies when writing or changing user-facing components, pages, layouts, or visual fixes. This tree has none. The product is a TCP JPEG client. `README.md:21-23` is `camera task -> latest_frame slot -> tcp sender task`. `README.md:47` says: "Transport is a long-lived raw TCP connection. There is no HTTP, websocket, JSON, delimiter, or text framing." `platformio.ini:8` is `framework = arduino`. `justfile:12-17` is `pio run` and `pio test`. Human-readable output is `Serial.printf` at `src/SerialLog.cpp:44-47`, not a document.

`frontend-design` applies when the request is how an interface should look or feel. This request forbids designing a page, a dashboard, or a component. There is no screen to ground a palette, a type scale, or a layout in.

`frontend-dev-guidelines` applies only when `package.json` has `@mui/material` (v7), `@tanstack/react-router`, and `@tanstack/react-query`, or the user adopts that stack. This is not that repo. No `package.json`. The three `library.json` files list `"dependencies": {}`. Do not follow that skill here, and do not fall through it into a UI build.

A later structure agent must not add, as part of the structure work:

- an HTML, CSS, TSX, JSX, Vue, or Svelte file
- a page, a dashboard, a component, Storybook, or a design-token set
- a `features/` tree, `routes/`, MUI, TanStack Router, TanStack Query, Suspense, or `sx` styles
- HTTP, a websocket, a captive portal, or a browser viewer beside the JPEG stream
- a `camera_fb_t*` escape so a view can paint pixels (`include/CameraFrame.h:16-18` forbids that)
- a split of `AppConfig.h`, `main.cpp`, or `TcpFrameSender.cpp` to satisfy the skill red flag "Components over 200 lines"
- a restyle of the serial log as an interface
- a second service, a repository layer, or domain events "for the UI"

The missing UI is the architecture. It is not a gap.

# Findings

None. Empty after the file list above. No UI smell to move. No id, severity, treatment, or destination file.

# Non-findings

Splits considered and rejected. The line cited is what makes the split a bad split.

1. Split `include/AppConfig.h` because it is 251 lines and the UI skill says components over 200 lines should split. Rejected. It is not a component. It is the one board's constants. `include/AppConfig.h:172` is `constexpr uint32_t FRAME_INTERVAL_MS = 1000 / TARGET_FPS;`, and `include/AppConfig.h:174-178` asserts that pair. `include/AppConfig.h:12-30` treats FPS, frame size, JPEG quality, frame-buffer count, and XCLK as one throttle list. Cutting the file would split one invariant. Behavior that must stay: those constants stay the single deployable config. No Fowler move. No characterization test, because there is no move.

2. Introduce `features/`, `routes/`, and an API module from the MUI and TanStack checklist. Rejected. `README.md:47` states there is no HTTP. `platformio.ini:8` is Arduino. `lib/frame_protocol/library.json:9` has an empty dependency object, same as the timing and log_level manifests. A features tree would be a new application, not a split of this one.

3. Split capture and send into a data container plus a presentation view so a screen can render the JPEG. Rejected. `include/CameraFrame.h:16-18` says there is deliberately no way to extract `camera_fb_t*` again. `include/CameraFrame.h:59` is the only `esp_camera_fb_return` in the tree. `src/main.cpp:121-123` returns the buffer when the sender loop iteration ends. A view that kept the pixels would hold a driver buffer. `include/CameraFrame.h:11-14` says one unreturned buffer wedges `esp_camera_fb_get()` forever. The pipeline that must stay is `src/main.cpp:68-100` (camera task), `include/LatestFrameSlot.h:15-16` (one frame, drop stale), `src/main.cpp:103-124` (TCP sender).

4. Turn the status lines into a dashboard. Rejected. `src/TcpFrameSender.cpp:26` is `WiFi.mode(WIFI_STA);`, a station client, not an access point or a server. Status text is `serial_log::info` at `src/TcpFrameSender.cpp:86-91` and `src/main.cpp:93-96`. `boards/goouuu_esp32_s3_cam.json:30-33` lists wifi and bluetooth as board connectivity, and `boards/goouuu_esp32_s3_cam.json:53` is the vendor URL string. Neither is a served page.

5. Treat `SerialLog` as a design-system surface and split labels from output. Rejected. `src/SerialLog.cpp:44-47` prints one line to `Serial`. `lib/log_level/src/LogLevel.h:19-22` keeps the predicate free of Serial, millis, and Arduino so host tests can run. A presentation split would pull hardware into that header or add a second output this board does not have. `test/test_log_level/test_log_level.cpp` already pins the level table. Do not move it.

6. Extract a page from the letters "html" in the tree. Rejected. The only hits are doc URLs: `include/README:39`, `lib/README:18`, `test/README:11`. They are not markup.

Wire format that must stay, and that none of the rejected splits may touch: `lib/frame_protocol/src/FrameProtocol.h:8-9` (`MAGIC_JPGD` `0x4A504744`, `HEADER_SIZE` 16, `CAMERA_ID_SIZE` 4). `README.md:51-62` is the 20-byte prefix, big-endian, JPEG at byte 20. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` pins header plus camera id as that 20-byte prefix. Do not change it.

Skipped: no PlatformIO build, no flash, no read of `include/credentials.h`, no walk of `.pio`. Risk: a gitignored file other than `credentials.h` could hide a page; `.gitignore` lists only `.pio`, editor files, and `include/credentials.h`, and the source glob found no web files.

Next action: leave this repo without a UI file.

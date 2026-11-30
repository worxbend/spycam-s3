Next action: do not change firmware. This note is the review.

Where the work is: `tasks/review-notes/06-security.md` only. Source, tests, `platformio.ini`, `justfile`, `README.md`, and git were not edited.

1. WiFi password does not reach a log line in this tree.
2. The `uint32_t` length cast matches the bytes sent for any frame this board can store.
3. A partial write stops the socket before the next frame.
4. Two findings: cleartext TCP (do not wrap it here), caret on `esp32-camera`.
5. No HTTP, cookies, SQL, or XSS in this tree. Do not add them.

# Files opened

Line counts are the last line read. Claimed counts that were checked: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. All seven match the file that was opened.

Skills, outside the repo:

- `/home/worxbend/.agents/skills/security-and-hardening/SKILL.md` (203 lines)
- `/home/worxbend/.agents/skills/security-and-hardening/references/hardening-patterns.md` (secrets, sensitive data, rate limit, dependency triage; file ends at 338)
- `/home/worxbend/.agents/skills/security-best-practices/SKILL.md` (78 lines)
- Directory listing only: `/home/worxbend/.agents/skills/security-best-practices/references/` (10 packs, names below). Those packs were not opened.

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

Search, not a file open: content search for `WIFI_PASSWORD`, `WIFI_SSID`, `password`, `ssid`, `credential`, `Serial.`, and `serial_log::` over `*.{h,cpp,ini,md,json}`. A second search for `static_cast<uint32_t>(payloadLen)`, `sendAll(`, `client_.stop`, `WIFI_PASSWORD`, `setTimeout`, and `persistent`. No `platformio.lock` or other lock name in those files.

Not opened: `include/credentials.h` (gitignored at `.gitignore:6`). `.pio` was not opened. Arduino-ESP32 `WiFiClient` and WiFi sources were not opened. No `pio` run, no `git log`, no advisory database.

# Skill verdict (applies or does not, and why)

`security-and-hardening` applies. This firmware crosses trust boundaries. The skill is the boundary pass, not a web-framework pass.

`security-best-practices` does not apply as a language pack. Its references directory has only Python (Django, Flask, FastAPI), JavaScript/TypeScript (Express, Next.js, React, Vue, jQuery, and a general web frontend), and Go. No Arduino C++ pack. Concrete pack guidance for this firmware is not available. Rules used here are only the ones that transfer: secrets, logging credentials, untrusted lengths, dependency pins in `platformio.ini`.

Rules that do not transfer, and must not be "fixed" into this tree:

- Hash the WiFi password with bcrypt, scrypt, or argon2. `WiFi.begin` needs the passphrase. A hash will not associate.
- HTTPS, HSTS, CSP, cookie flags, CORS, CSRF. There is no HTTP. `README.md:47` says: "Transport is a long-lived raw TCP connection. There is no HTTP, websocket, JSON, delimiter, or text framing."
- SQL parameterization, XSS encoding, SSRF URL filters, session cookies, LLM output checks. None of those surfaces exist in the files opened.
- Express rate-limit numbers. This device is one TCP client, not an API.

Trust boundaries, from the code that was opened:

- `include/credentials.h`, copied in `include/AppConfig.h:7-9` and `include/AppConfig.h:49-53`, then the macros are undefined at `include/AppConfig.h:61-63`.
- WiFi association. `src/TcpFrameSender.cpp:119` passes the SSID and password to `WiFi.begin`.
- TCP peer. `src/TcpFrameSender.cpp:148` connects out. This binary does not read a length from the peer.
- JPEG bytes from the sensor. `src/CameraManager.cpp:93` wraps `esp_camera_fb_get()`. `include/CameraFrame.h:51-53` exposes `data()` and `size()` only.
- Serial log. `src/SerialLog.cpp:44-47` prints to `Serial`. `boards/goouuu_esp32_s3_cam.json:14` sets `ARDUINO_USB_CDC_ON_BOOT=1`.

Assets: the WiFi passphrase, and the live JPEG. There is no account table, no payment data, and no stored archive. `include/LatestFrameSlot.h:15-16` keeps one frame and drops the stale one.

STRIDE. Short table. Mitigation is what the opened code does, not a wish.

| Threat | Boundary | What the code does |
| --- | --- | --- |
| Spoofing | TCP peer | No peer authentication. `src/TcpFrameSender.cpp:148` connects to the configured host and port. `include/AppConfig.h:99` sends camera id `10` in the clear. It is not a secret. |
| Tampering | TCP bytes, JPEG | No MAC on the frame. `test/test_frame_protocol/test_frame_protocol.cpp:20-22` says the receiver trusts the header and does not resync on a bad magic. The client does not parse bytes from the peer. |
| Repudiation | Serial | Log is local and volatile. Sequence numbers are not signed. No audit store. |
| Information disclosure | Passphrase, JPEG, serial | Passphrase is not logged (check below). JPEG goes out as raw TCP (SEC-1). Serial at Info logs IP, MAC, and RSSI, not the passphrase. |
| Denial of service | Peer, sensor | `include/AppConfig.h:194` caps one send. Connect failure uses `timing::Backoff`. One slot drops stale frames. A peer that accepts can hold a send until that cap, then the client reconnects. |
| Elevation | None | No accounts. No shell built from input. No parser of peer bytes. Nothing to elevate. |

Password check. The passphrase cannot reach a log line in this tree. The only runtime use is `src/TcpFrameSender.cpp:119`: `WiFi.begin(app_config::WIFI_SSID, app_config::WIFI_PASSWORD);`. The log on that path is `src/TcpFrameSender.cpp:117`, `serial_log::info("Connecting WiFi");`, with no password argument. The connected line is `src/TcpFrameSender.cpp:132-135`: `ip=%s mac=%s rssi=%ld`. Startup logs the TCP host, port, camera id, and FPS at `src/main.cpp:135-139`. SSID is also not a format argument. Every `serial_log::` format string opened above is a literal. `src/SerialLog.cpp:37` caps a line at 192 bytes and marks a cut. That cap does not hide a password, because the password is not passed. This does not speak for Arduino-ESP32 or IDF sources under `.pio`. Those were not opened.

Length check. `src/TcpFrameSender.cpp:45` takes `size_t payloadLen`. `src/TcpFrameSender.cpp:59` casts it to `uint32_t` for the header. `src/TcpFrameSender.cpp:67` sends `payloadLen` bytes, not a second copy of the cast. `lib/frame_protocol/src/FrameProtocol.h:20-24` writes that field as big-endian `uint32`. `README.md:7` gives this board 8 MB PSRAM. `src/CameraManager.cpp:36` puts the frame buffer in PSRAM or DRAM. `boards/goouuu_esp32_s3_cam.json:48` gives maximum RAM 327680. A buffer that fits in that PSRAM also fits in `uint32`. The cast and `sendAll` then name the same count. Zero length never reaches the cast: `src/TcpFrameSender.cpp:46-48` returns false. No opened file states `sizeof(size_t)`. This review did not compile. A corrupt `frame_->len` above `2^32-1` would make the header and the send count diverge only if `size_t` were wider than `uint32_t`. Do not widen the wire field. The receiver trusts the header (`test/test_frame_protocol/test_frame_protocol.cpp:20-22`). `-Wconversion` is off on purpose at `platformio.ini:19-26`, so the compiler is not asked to warn about the cast. That is not a truncation on a frame this board can store.

Partial-write check. A short write does not get the next frame on the same socket. `src/TcpFrameSender.cpp:165-184` returns false when `connected()` is false or `SEND_TIMEOUT_MS` is exceeded. A non-zero short write advances `sent` and loops. A zero write waits and retries until that timeout. `src/TcpFrameSender.cpp:65-67` sends header, then camera id, then payload, and stops the chain on the first false. `src/TcpFrameSender.cpp:70-74` then calls `disconnect()`. `src/TcpFrameSender.cpp:103-108` calls `client_.stop()` even if `connected()` is already false. The next frame is a new `connect` in `src/TcpFrameSender.cpp:140-148`. `README.md:76` says disconnects are normal and the client reconnects. Send failure does not call `waitBackoff`. Connect failure does, at `src/TcpFrameSender.cpp:150-151`. A peer that accepts the handshake clears backoff at `src/TcpFrameSender.cpp:156` before a frame has been sent. Each failed send is still bounded by `SEND_TIMEOUT_MS`, and the socket is stopped first. Do not "fix" the missing backoff by leaving the socket open.

`WiFi.persistent(false)` at `src/TcpFrameSender.cpp:28` is the control that asks the stack not to store the passphrase. Do not remove it.

No Critical finding. No committed passphrase was opened. `.gitignore:6` ignores `include/credentials.h`. `README.md:84-89` shows a placeholder define, not a live secret. This review did not read that header and did not search git history.

# Findings

### SEC-1

- id: SEC-1
- severity: Major
- smell or rule: Sensitive data on an unauthenticated channel. Skill rule "use HTTPS for external communication" does not fit as written: this is not HTTP. The rule that transfers is: the JPEG and the frame header leave the device with no peer check and no confidentiality.
- file:line: `src/TcpFrameSender.cpp:148`
- evidence quote: `const bool connected = client_.connect(host_, port_, app_config::TCP_CONNECT_TIMEOUT_MS);`
- maintenance cost: Anyone who can answer `include/AppConfig.h:91` (`192.168.1.200`) and `include/AppConfig.h:95` (port `5000`), or sit on that path, receives the JPEG. The client cannot tell. A later "security" edit that turns this into HTTP, a second service, or a new header will break the receiver and still not be a review of this boundary. The project already records the bypass: `README.md:47` requires raw TCP.
- behavior that must stay: 20-byte prefix, magic `0x4A504744`, big-endian. `lib/frame_protocol/src/FrameProtocol.h:8-10` is magic, 16-byte header, 4-byte camera id. `README.md:51-62` is the layout. Pipeline stays camera task (`src/main.cpp:68-100`), one slot (`include/LatestFrameSlot.h:15-16`), TCP sender (`src/main.cpp:103-124`). `include/CameraFrame.h:59` stays the only `esp_camera_fb_return`. A failed send still `stop()`s the client before another header. `WiFi.persistent(false)` stays.
- one Fowler or McConnell treatment: McConnell barricade. One place owns the dirty socket: `TcpFrameSender`. A later protection, if a human asks, wraps bytes there. It does not spread into `FrameProtocol`, the camera task, or a new process.
- destination files: none in this pass. If a human later asks, `src/TcpFrameSender.cpp` only. Not `lib/frame_protocol/src/FrameProtocol.h`.
- characterization test to add before the move: do not add one. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` already pins the 20-byte prefix. Run that test before any sender edit. It must still expect magic `4A 50 47 44` and camera id after the 16-byte header.
- stop condition: that 20-byte expectation is unchanged. No HTTP server, no websocket, no cookie, no SQL, no XSS filter, no second service. Skill Ask First: a new authentication flow needs a human. This note does not approve one.

### SEC-2

- id: SEC-2
- severity: Minor
- smell or rule: Dependency pin. Transferable supply-chain rule. Not a claimed CVE. No advisory database was queried.
- file:line: `platformio.ini:29`
- evidence quote: `espressif/esp32-camera@^2.0.4`
- maintenance cost: The caret accepts a later 2.x on the next install. `justfile:65-67` runs `pio pkg install`. Two builds can link different camera code. The platform line is already exact: `platformio.ini:6` is `espressif32@6.7.0`. The three private libs declare `"dependencies": {}` (`lib/frame_protocol/library.json:9`, and the same line in `lib/timing/library.json` and `lib/log_level/library.json`). No lockfile name was found in the opened tree. `.pio` was not opened, so the resolved camera version is not known here. Do not invent one.
- behavior that must stay: Camera constants stay in `include/AppConfig.h`. `CAMERA_FB_COUNT` stays at least 2 (`include/AppConfig.h:136-139`). JPEG wire layout stays the 20-byte prefix. Native tests stay free of `esp_camera` (`platformio.ini:33` is `test_build_src = false`).
- one Fowler or McConnell treatment: McConnell, keep the configuration in the one file that already owns it. Replace the caret with an exact version a human read from the resolved install. No new manifest, no new service.
- destination files: `platformio.ini` only.
- characterization test to add before the move: none that reads the version. Before the pin edit, the existing native tests are the characterization: `test/test_frame_protocol/test_frame_protocol.cpp`, `test/test_log_level/test_log_level.cpp`, `test/test_timing/test_timing.cpp`. They do not link `esp32-camera`. This review did not run them.
- stop condition: the only version edit is `platformio.ini:29`. No caret. The exact version comes from a resolved install a human read, not from this note. `AppConfig.h` camera constants and `FrameProtocol.h` are untouched in that edit.

# Non-findings

Splits considered and rejected. The line cited is what makes the split a bad split.

1. Add a log of the SSID or the passphrase "so WiFi failures are diagnosable." Rejected. `src/TcpFrameSender.cpp:117` already says connect started, and `src/TcpFrameSender.cpp:127` already says timeout, with no secret argument. `src/TcpFrameSender.cpp:119` is the only call that has the passphrase. A format argument there would put it on the USB CDC log (`boards/goouuu_esp32_s3_cam.json:14`). `include/AppConfig.h:61-63` undefines the macros after one copy so a later include cannot log the macro by accident. The remaining name is `app_config::WIFI_PASSWORD`. Do not pass it to `serial_log`.

2. Split `include/AppConfig.h` so the secret lives in a new module, service, or repository. Rejected. `include/AppConfig.h:37-63` is already the one copy, and the file is the one board's constants, not two reasons to change. `include/AppConfig.h:172` ties `FRAME_INTERVAL_MS` to `TARGET_FPS`. Cutting the secret into another deployable is a second system. `.gitignore:6` is the commit control. Do not commit `include/credentials.h`. Do not bcrypt the passphrase (`src/TcpFrameSender.cpp:119` has to send the real one).

3. Widen the payload length to 64 bits, or split a second length type into `FrameProtocol.h`, because of the cast at `src/TcpFrameSender.cpp:59`. Rejected. `README.md:55` fixes that field as `uint32` big-endian. `README.md:7` and `src/CameraManager.cpp:36` bound a real buffer to PSRAM or DRAM, both under `2^32`. `src/TcpFrameSender.cpp:67` sends the same `payloadLen` the cast came from. A second width would desync the receiver that `test/test_frame_protocol/test_frame_protocol.cpp:20-22` says trusts the header. No `sizeof(size_t)` was measured here. Do not pretend a host-width assert belongs in the portable header. `lib/frame_protocol` stays free of Arduino.

4. Keep the TCP socket after a short write and append the next header, or retry the same frame in place. Rejected. `test/test_frame_protocol/test_frame_protocol.cpp:20-22` says there is no resync on a bad magic. A partial header plus the next frame on the same stream never lines up again. `src/TcpFrameSender.cpp:70-74` and `src/TcpFrameSender.cpp:107` stop the socket instead. That stop is the resync. `src/TcpFrameSender.cpp:160` is the only `sendAll`. Do not add a caller that ignores its false return. Do not add a raw `camera_fb_t*` so a repair path can resend pixels. `include/CameraFrame.h:16-18` forbids that escape. `include/CameraFrame.h:11-14` says one unreturned buffer wedges capture forever.

5. Add an HTTP server, a cookie session, a SQL store, or an XSS filter as the security fix. Rejected. `README.md:47` says there is no HTTP. No query, no HTML, and no cookie exist in the files opened. `src/TcpFrameSender.cpp:26` is `WiFi.mode(WIFI_STA)`, a station client. `boards/goouuu_esp32_s3_cam.json:30-33` lists bluetooth next to wifi. No opened firmware file starts bluetooth. Do not start it because the board profile names it.

6. Parse the sensor JPEG, cap it with an invented maximum, or drop `CameraFrame` so a validator can hold the buffer. Rejected. The length is the driver's `frame_->len` via `include/CameraFrame.h:53`, not a length read from the TCP peer. `src/TcpFrameSender.cpp:46-48` already rejects null and zero. A second cap that is not in the code would be a guess. The peer's bytes are not parsed. Adding a parser would be a new trust boundary this client does not have.

Skipped: no PlatformIO build, no `pio pkg list`, no flash, no read of `include/credentials.h`, no walk of `.pio`, no `git log`, no advisory lookup, no read of `WiFiClient::write` or `WiFiClient::stop`. Risk: a core log line could still print the SSID; git history could still hold `credentials.h` from before `.gitignore:6`; the caret may already have resolved to a version this note did not see. None of those were checked. Do not treat this note as a CVE clearance.

Next action: leave the source tree unchanged until a human accepts the raw TCP bypass or asks for a barricade inside `TcpFrameSender` only.

Next action: do not split a module from this note. Firmware was not edited.

# Files opened

Line counts are the last line read. Claimed counts checked: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. All seven match.

Skills, outside the repo:

- `/home/worxbend/.agents/skills/clean-code-guard/SKILL.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/review-checklist.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/solid.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/naming-and-functions.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/comments-and-formatting.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/dry-kiss-yagni.md`
- `/home/worxbend/.agents/skills/clean-code-guard/references/ai-failure-modes.md`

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

Not opened: `include/credentials.h` (gitignored). No git log. No `.pio`.

# Skill verdict (applies or does not, and why)

Applies, review mode only. The ask is an audit, not an edit. Checklist sections A through E were walked. No code was changed.

SRP here is one actor per module, not one method and not a line cap. A file under 200 lines is not a god file unless it has two unrelated reasons to change. Over 200 lines is the same test. `include/AppConfig.h` is 251 lines and still one actor: the person who tunes this one board. The length is the throttle guide at `include/AppConfig.h:12-35` plus a constraint comment on each knob. It is not two subsystems.

Function length is a hint. Longest function is `TcpFrameSender::sendFrame` at `src/TcpFrameSender.cpp:42-101`. Decision points are the `if`s at lines 46, 52, 70, 85, and 94, plus the `&&` chain at line 65. Nesting is one `if`. That is under the cyclomatic-10 and nesting-5 ceilings by inspection of those lines, not by a tool. No new file.

No boolean flag that selects a second function. `makeCameraConfig(bool hasPsram)` at `src/CameraManager.cpp:9` picks three fields. The pin list does not branch. No function returns a value and mutates a second fact the caller must interpret. `takeLatest` and `Backoff::nextDelayMs` return the thing the command takes. That is the command.

Comments that only restate a name are few (`include/AppConfig.h:71-76`). Comments that carry a rule the type does not say stay. Examples: FPS integer division at `include/AppConfig.h:166-171`, one-buffer stall at `include/AppConfig.h:145-148`, stack depth in bytes at `include/AppConfig.h:213-216`.

DRY: duplicated varargs wrappers in `src/SerialLog.cpp:72-102` are the C boundary. The rule is `logMessage` at `src/SerialLog.cpp:30`. Camera status text and sender status text are different counters. Not one knowledge.

No speculative interface. The three `library.json` files have `"dependencies": {}`. `lib/frame_protocol`, `lib/timing`, and `lib/log_level` include only `stdint.h` or `stddef.h`. No Arduino, FreeRTOS, or `esp_camera` in those headers. Hardware stays in `include/` and `src/`.

No catch-all that returns success. No hardcoded success return. No second `esp_camera_fb_return`. The only call is `include/CameraFrame.h:59`. The only `camera_fb_t*` sites are `include/CameraFrame.h:16`, `:23`, `:59`, and `:64`. No raw-pointer getter.

Wire prefix stays. `lib/frame_protocol/src/FrameProtocol.h:8-9` is magic `0x4A504744` and a 16-byte header. Camera id is 4 bytes at `FrameProtocol.h:10`. `test/test_frame_protocol/test_frame_protocol.cpp:141-154` pins the 20-byte prefix. Do not change it.

Names. `camera_manager`, `TcpFrameSender`, and `LatestFrameSlot` do not hide a second job. `Manager` is a weak word. A rename does not pay. Detail in non-findings 4, 5, and 6.

# Findings

None. Empty after the file list above. No id, severity, smell, destination file, or characterization test. A later pass must not invent a move to fill this section.

# Non-findings

Splits considered and rejected. The line cited is what makes the split a bad split.

1. Split `include/AppConfig.h` because it is 251 lines, into image policy, link policy, and task policy. Two reasons considered: JPEG and FPS (`include/AppConfig.h:122-172`) versus task core and priority (`include/AppConfig.h:230-249`). Rejected. They are one deployable. `include/AppConfig.h:172` is `FRAME_INTERVAL_MS = 1000 / TARGET_FPS`, and `src/TcpFrameSender.cpp:94` compares send time to that same interval. `include/AppConfig.h:239` asserts sender priority above camera priority. `include/AppConfig.h:129-133` says `CAMERA_FB_COUNT` is 2 because the slot holds a buffer until the send ends. A second header would split one rule. Behavior that must stay: one set of knobs, those asserts, the 20-byte wire format untouched. No Fowler extract class. No test, because there is no move.

2. Extract WiFi from `TcpFrameSender` because the file is 199 lines and the name says TCP. Two reasons considered: station join (`src/TcpFrameSender.cpp:110-138`) versus JPGD write (`src/TcpFrameSender.cpp:42-68`). Rejected. `src/TcpFrameSender.cpp:116` calls `disconnect()` inside `ensureWifiConnected`. The same `backoff_` resets on WiFi success (`:136`), TCP success (`:156`), and a successful send (`:78`). `README.md:29` says the sender task owns WiFi and TCP. `TcpFrameSender.h:27-28` keeps both steps private. `sendFrame` stays one sequence: the prefix is already `frame_protocol`, the byte loop is already `sendAll` at `src/TcpFrameSender.cpp:160`. A `WirePrefix` type would have one caller. YAGNI. Behavior that must stay: one reconnect policy, header then camera id as two writes, caller still owns the `CameraFrame`.

3. Move `cameraTask` and `senderTask` out of `src/main.cpp` (167 lines). Two reasons considered: capture pacing (`src/main.cpp:68-100`) versus connect-take-send (`src/main.cpp:103-124`). Rejected. Both close over `latestFrame` and `sender` in the anonymous namespace at `src/main.cpp:16-17`. A second file needs a new owner or external linkage for one board. That is a second pattern, not a second actor. `startTask` at `src/main.cpp:40-42` has six parameters because `xTaskCreatePinnedToCore` does. Both call sites sit in `setup()` at `src/main.cpp:151-158`. A task-spec type would have one consumer. No Introduce Parameter Object.

4. Rename `camera_manager` or split init from capture. `Manager` is the banned generic. Rejected as a rename and as a split. The name does not hide a second job. `include/CameraManager.h:5-6` says the peripheral is singular and `esp_camera` owns the state, so there is no object. Public surface is `begin` and `capture` (`include/CameraManager.h:9-11`). Pins already live in `include/CameraPins.h:5`. A rename touches the namespace and `src/main.cpp:78` and `:146` and reveals nothing. `makeCameraConfig(bool)` stays one function: splitting on `hasPsram` would copy the pin assigns at `src/CameraManager.cpp:14-29`. The bool selects data, not a second routine. Behavior that must stay: `capture` returns `CameraFrame(esp_camera_fb_get())` at `src/CameraManager.cpp:91-94`, and only `CameraFrame` returns the buffer.

5. Rename `TcpFrameSender` to something that says WiFi. Rejected. Callers see `begin`, `ensureConnected`, `sendFrame`, `disconnect` (`include/TcpFrameSender.h:18-23`). WiFi is how `ensureConnected` becomes true (`src/TcpFrameSender.cpp:34-39`), not a second public job. A wider name (`NetworkSender`, `Uplink`) is vaguer. The file still changes when the link policy changes. Rename does not pay.

6. Rename or split `LatestFrameSlot`. Rejected. The name matches the contract at `include/LatestFrameSlot.h:15-16`: one frame, drop the one the sender has not taken. `put` and `takeLatest` are the two sides of that handoff, not two actors. Do not split the lock out of `put`. `src/LatestFrameSlot.cpp:26-36` moves the stale frame out under the mutex and returns it to the driver only after `xSemaphoreGive`, because the driver call must not run while the sender blocks on `mutex_`. Do not split `takeLatest` into peek plus clear. `src/LatestFrameSlot.cpp:65-70` moves `frame_` out under the mutex. A query beside that races the other task. `due`-style CQS does not apply: `takeLatest` is a command whose result is the frame.

7. Split `timing::IntervalTimer::due` into a pure query and a mark, because `due` is a predicate that writes `lastAt_` (`lib/timing/src/Timing.h:13-19`). Rejected. The class comment at `lib/timing/src/Timing.h:7-8` is the contract: fire at most once per interval. A second method lets a caller observe without consuming. `test/test_timing/test_timing.cpp:22-28` already pins rearm from the firing time, and `:30-37` pins wrap. Call sites are the status logs at `src/main.cpp:91` and `src/TcpFrameSender.cpp:85`. A rename to `consumeIfDue` does not reveal a second job. No Fowler rename.

8. Fold `lib/log_level` back into `src/SerialLog.cpp`, or move `SerialLog` into `lib/`. Rejected. `lib/log_level/src/LogLevel.h:19-22` is the reason for the split: level order is arithmetic, with no `Serial` and no `millis`, so `test/test_log_level/test_log_level.cpp` can run on the host. `platformio.ini:31-36` is the native env that depends on that. Merging pulls Arduino into the test or drops the table. The four wrappers at `src/SerialLog.cpp:72-102` stay. A macro would hide the printf format attribute on `include/SerialLog.h:12-15`. Not duplicated knowledge.

9. Move `CameraFrame` into `lib/frame_protocol` or add a `camera_fb_t*` getter so another module can return the buffer. Rejected. `include/CameraFrame.h:59` calls `esp_camera_fb_return`. That header is hardware. `lib/frame_protocol/library.json:4` says the protocol lib stays free of `esp_camera`. `include/CameraFrame.h:16-18` forbids a raw-pointer escape so the return site stays the only one. Behavior that must stay: the destructor and the move assignment are the only return paths (`include/CameraFrame.h:25` and `:37-44`).

10. Inline `buildCameraId` into `writeU32Be`, or merge header and camera id into one 20-byte builder. Rejected. `lib/frame_protocol/src/FrameProtocol.h:28-31` names the 4-byte field. `src/TcpFrameSender.cpp:58-67` writes 16 bytes, then 4, then the JPEG. `README.md:65` says the client sends the prefix as two writes. `test/test_frame_protocol/test_frame_protocol.cpp:138-154` pins the concatenation. One builder would not remove a second actor. Do not change the prefix.

11. Split `test/test_frame_protocol/test_frame_protocol.cpp` because it is 172 lines. Rejected. It is one reason: the wire layout. `test/test_frame_protocol/test_frame_protocol.cpp:20-23` compares literals, not a decoder in the same file. Splitting header tests from the 20-byte test would let those drift apart.

12. Strip `include/AppConfig.h` comments to get the file under 200 lines, and treat that as a split. Rejected. It is not a move. The guide at `include/AppConfig.h:12-35` is the order to shed load. The static asserts already encode some rules (`:137-139`, `:174-178`, `:196-198`, `:239-241`). They do not encode FPS rounding (`:166-171`), the no-PSRAM stall (`:145-148`), or stack size in bytes (`:213-216`). Deleting those comments deletes the only copy of that knowledge. The enumerator comments at `:71-76` restate `None`, `FlipV`, and `FlipH`. Leave them. Four words are cheaper than a comment sweep that takes the real constraints with it.

Skipped: no `pio` build, no `just test`, no `pio check`, no git history, no read of `include/credentials.h`, no read of the installed `esp_camera` headers. Risk: `camera_manager::begin` returns true when `esp_camera_sensor_get` is null (`src/CameraManager.cpp:80-88`). That is a behavior question, not two actors, and it was not confirmed against the driver. Do not "fix" it inside a structure move.

Next action: leave these files in place.

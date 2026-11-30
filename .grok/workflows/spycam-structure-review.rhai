let meta = #{
    name: "spycam-structure-review",
    description: "Skill-scoped review of spycam-s3 structure, smells, and boundaries, then a plan for later agents",
    when_to_use: "Deep read-only structure review of this ESP32-S3 camera firmware. Writes tasks/REVIEW.md, tasks/plan.md, and tasks/todo.md. Does not edit firmware.",
    phases: [
        #{ title: "Review", detail: "one reviewer per skill cluster" },
        #{ title: "Skeptic", detail: "reject god-class and DDD claims that the code does not support" },
        #{ title: "Plan", detail: "detailed review plus gradual split plan" },
    ],
};

fn job(label, prompt) {
    #{
        prompt: prompt,
        label: label,
        capability_mode: "read-write",
    }
}

let root = "/home/worxbend/Projects/spycam-s3";
let notes = root + "/tasks/review-notes";

let rules = "";
rules += "Repo root: " + root + ". ";
rules += "Read the code with read_file and grep before you write. Do not answer from memory. ";
rules += "Read every firmware file: include/*.h, src/*.cpp, lib/*/src/*.h, test/*/*.cpp, platformio.ini, justfile, README.md, boards/goouuu_esp32_s3_cam.json. ";
rules += "Cite only lines you opened. file:line or do not claim it. ";
rules += "Do not edit firmware, tests, platformio.ini, justfile, README, or git. ";
rules += "Write exactly one markdown file, the path named below. Overwrite that file only. ";
rules += "Baseline already on main, commit 71e0ef4: lib/frame_protocol, lib/timing, and lib/log_level stay free of Arduino, FreeRTOS, and esp_camera. Hardware stays in include/ and src/. ";
rules += "Pipeline is camera task, then LatestFrameSlot (one frame, drop stale), then TCP sender. ";
rules += "JPGD wire prefix is 20 bytes, magic 0x4A504744, big-endian. Do not change it. ";
rules += "CameraFrame is the only owner that calls esp_camera_fb_return. Do not add a raw-pointer escape. ";
rules += "include/credentials.h is gitignored. Do not commit secrets. ";
rules += "This is one board and one deployable. No microservices, no web UI, no repository layer, no domain events, no aggregate root theater. ";
rules += "DDD here means one ubiquitous language per bounded context and a file that changes for one reason. ";
rules += "A file under 200 lines is not a god file unless it has two unrelated reasons to change. Name both reasons from the code. ";
rules += "Line counts at review start: AppConfig.h 251, TcpFrameSender.cpp 199, main.cpp 167, test_frame_protocol.cpp 172, SerialLog.cpp 104, CameraManager.cpp 96, LatestFrameSlot.cpp 73. Verify, do not trust. ";
rules += "Empty findings are valid only after you list every file you opened. ";

let shape = "";
shape += "Report shape, with these headings: Files opened. Skill verdict (applies or does not, and why). ";
shape += "Findings. Each finding: id, severity Critical Major or Minor, smell or rule name, file:line, evidence quote, maintenance cost, behavior that must stay, one Fowler or McConnell treatment, destination files, characterization test to add before the move, stop condition. ";
shape += "Non-findings: splits you considered and rejected, with the file:line that made them a bad split. ";
shape += "No scores. No invented timings. No invented Ontoly node ids. ";

phase("Review");

let jobs = [];

let p = rules + shape;
p += "Skills to read first, full SKILL.md: /home/worxbend/.agents/skills/clean-code-guard/SKILL.md and references/review-checklist.md, references/solid.md, references/naming-and-functions.md. ";
p += "Review mode. Do not edit code. Apply SRP as one actor per module, function size as a hint not a quota, CQS, comments that only narrate the next line, DRY as duplicated knowledge not duplicated text, no speculative interface. ";
p += "Flag CameraManager, TcpFrameSender, and LatestFrameSlot names only if the name hides a second job. Manager is already a known weak name; say whether a rename pays for itself. ";
p += "Write " + notes + "/01-clean-code-guard.md";
jobs.push(job("clean-code-guard", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/code-complete/SKILL.md and code-complete.mini.md. ";
p += "Judge routine cohesion, variable names, data clumps (host, port, timeouts), control flow in sendAll and takeLatest, and checks at trust boundaries (JPEG length, WiFi credentials, socket writes). ";
p += "Do not demand a class for every routine. Namespaces are acceptable. ";
p += "Write " + notes + "/02-code-complete.md";
jobs.push(job("code-complete", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/code-perfection/SKILL.md and references/smells.md, plus /home/worxbend/.agents/skills/refactoring-guru/SKILL.md and refactoring-guru.mini.md. ";
p += "Name only catalog smells that have a present maintenance cost. One treatment per smell: Extract Class, Move Function, Introduce Parameter Object, Remove Flag Argument, or say the smaller treatment is enough. ";
p += "Pay special attention to AppConfig.h divergent change and TcpFrameSender feature mix (WiFi station, TCP session, JPGD send, counters). ";
p += "Reject a split that only moves the same complexity. ";
p += "Write " + notes + "/03-smells-refactor.md";
jobs.push(job("smells", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/code-review/SKILL.md and /home/worxbend/.agents/skills/code-review-and-quality/SKILL.md. ";
p += "This is a whole-tree review of main at HEAD, not a PR. Five axes: correctness, readability, architecture, security, performance. ";
p += "Severity only for a concrete failure path: trigger, impact, file:line, smallest fix. ";
p += "Structural remedy must name the move. Presumptive blocker only if a change would add a god file or a one-implementation interface. ";
p += "Mark unverified hypotheses. Do not claim a bug you cannot trace. ";
p += "Write " + notes + "/04-code-review.md";
jobs.push(job("code-review", p));

p = rules + shape;
p += "Skill to read first: /home/worxbend/.agents/skills/performance-engineering/SKILL.md. ";
p += "k6, Locust, py-spy, and pprof do not apply to this firmware. Say so. ";
p += "Map load, stress, and soak onto the device: capture interval, send time versus FRAME_INTERVAL_MS, stale drops, reconnect backoff, heap and PSRAM, stack high-water, fb_count. ";
p += "Do not invent milliseconds. Quote the constants. Separate capture rate from successful send rate. ";
p += "Do not propose a load test against any host. A bench plan must say the operator runs it on their own board. ";
p += "Structure advice only when a hot path is mixed into a file that also holds cold policy. ";
p += "Write " + notes + "/05-performance.md";
jobs.push(job("performance", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/security-and-hardening/SKILL.md and /home/worxbend/.agents/skills/security-best-practices/SKILL.md. ";
p += "security-best-practices language packs are Python, JavaScript, and Go. They do not cover Arduino C++. Say that, then apply only rules that transfer: secrets, logging credentials, untrusted lengths, dependency pins in platformio.ini. ";
p += "Trust boundaries: credentials.h, WiFi, TCP peer, JPEG bytes from the sensor, serial log. ";
p += "STRIDE in a short table. No HTTP, no cookies, no SQL, no XSS. Do not invent those findings. ";
p += "Check whether WIFI password can reach a log line. Check payload length cast to uint32. Check partial write then disconnect. ";
p += "Write " + notes + "/06-security.md";
jobs.push(job("security", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/embedded-device-protocols/SKILL.md and references/camera-and-wire.md and references/board-contracts.md. ";
p += "Also read /home/worxbend/.agents/skills/cpp-obs-plugin-development/SKILL.md only to decide applicability. This repo has no libobs, no Qt, no OBS frontend. If that skill does not apply, say so in one paragraph and do not import OBS patterns. ";
p += "Search /home/worxbend/.agents/skills for other C or C++ skill files. Name each one you opened and whether it applies. ";
p += "Trace buffer ownership: esp_camera_fb_get, CameraFrame, LatestFrameSlot::put drop path, takeLatest, sendFrame borrow, destructor return. One owner releases on success and on every failure. ";
p += "Partial TCP write must close the socket. Reconnect must not hold a frame. ";
p += "Pin map lives only in CameraPins.h. Do not propose pin changes. ";
p += "Do not flash, monitor, or open a serial port. ";
p += "Write " + notes + "/07-embedded-cpp.md";
jobs.push(job("embedded", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/architecture/SKILL.md, /home/worxbend/.agents/skills/architecture-patterns/SKILL.md, /home/worxbend/.agents/skills/strategic-ddd/SKILL.md and references/rules.md, /home/worxbend/.agents/skills/architecture-review/SKILL.md. ";
p += "Run `command -v ontoly` or look for an Ontoly config. If Ontoly is absent, write architecture-review: not runnable, and do not invent graph node ids. ";
p += "Classify the project. Compare at least two options, including the simplest: keep the current modular firmware and extract only mixed-reason files. ";
p += "Reject Clean Architecture rings, hexagonal ports with one adapter, CQRS, and event sourcing unless you can show a second delivery channel or a second adapter that exists today. ";
p += "Context map from the code that exists, not a wished map. Suggested context names only where a file already mixes languages: board pins, capture, latest-frame policy, link (wifi and tcp), wire (JPGD), diagnostics, composition root. ";
p += "Mark any split you cannot see in the code as not built. ";
p += "Quality attributes, ranked, with the ranking written down: frame freshness, no wedged camera, reconnect, host-testable protocol, small firmware, one maintainer. ";
p += "Write " + notes + "/08-architecture-ddd.md";
jobs.push(job("architecture", p));

p = rules + shape;
p += "Skills to read first: /home/worxbend/.agents/skills/frontend-ui-engineering/SKILL.md, /home/worxbend/.agents/skills/frontend-design/SKILL.md, /home/worxbend/.agents/skills/frontend-dev-guidelines/SKILL.md. ";
p += "Search the tree for html, css, tsx, jsx, vue, and svelte. Expect none. ";
p += "If there is no UI, the verdict is does not apply. Do not design a page, a dashboard, or a component. Say what a later agent must not add as part of the structure work. ";
p += "frontend-dev-guidelines applies only to MUI and TanStack repos. This is not one. ";
p += "Write " + notes + "/09-frontend.md";
jobs.push(job("frontend", p));

let reviewed = parallel(jobs);
let ok = 0;
for r in reviewed {
    if r != () && r.success {
        ok += 1;
    }
}
log(ok.to_string() + "/9 review notes requested");

phase("Skeptic");

let skeptic = "";
skeptic += rules;
skeptic += "You are the skeptic. Read every file in " + notes + " plus the firmware files those notes cite. ";
skeptic += "Default is reject. Keep a finding only when you can open the cited lines and the cost is real. ";
skeptic += "Reject a god-class claim when the type has one reason to change. ";
skeptic += "Reject a new interface, port, or base class with one implementation. ";
skeptic += "Reject moving JPGD field order, pin numbers, fb_count minimum, or CameraFrame ownership. ";
skeptic += "Reject splitting CameraManager.cpp while it only configures and captures one sensor. ";
skeptic += "Reject a task whose title contains and. ";
skeptic += "Write " + notes + "/10-skeptic.md with two lists: Keep (id, file:line, why the cost is real) and Drop (id, why it fails). ";
skeptic += "End with the largest split that is still justified, and the smallest file set for that split. ";

let skeptic_result = agent(skeptic, #{ label: "skeptic", capability_mode: "read-write" });
if skeptic_result == () || !skeptic_result.success {
    log("skeptic failed; plan must say so");
}

phase("Plan");

let plan = "";
plan += "Read /home/worxbend/.agents/skills/planning-and-task-breakdown/SKILL.md and follow its task template. ";
plan += "Read every note in " + notes + " and the firmware files they cite. The skeptic file wins on conflicts. ";
plan += "If a note file is missing, say so. Do not invent its findings. ";
plan += "Do not edit firmware, tests, platformio.ini, justfile, README, or git. ";
plan += "Write three files. ";
plan += "1. " + root + "/tasks/REVIEW.md — detailed review for a later implementing agent. ";
plan += "Sections: Scope and HEAD commit. Baseline to preserve (71e0ef4 library split, JPGD, CameraFrame ownership, credentials.h gitignore, no UI). ";
plan += "Context map that exists today, and the target map that is only an extract of mixed files. ";
plan += "Skill-by-skill verdict, including skills that do not apply (frontend, OBS plugin, Ontoly, k6). ";
plan += "Findings the skeptic kept, ordered by leverage, each with file:line, smell, treatment, behavior that must not change, test to add first, and stop condition. ";
plan += "Findings dropped, and why. ";
plan += "Target tree after all accepted splits, as a file tree, with one reason to change per file. ";
plan += "What must not be built. ";
plan += "2. " + root + "/tasks/plan.md — implementation plan. Overview. Architecture decision: modular firmware, not Clean/Hexagonal/full tactical DDD, with the reason. ";
plan += "Dependency-ordered phases. Each task uses the planning template: description, acceptance criteria, verification, dependencies, files likely touched, size XS S or M. ";
plan += "No task touches more than 5 files. No task title with and. ";
plan += "First tasks are characterization tests on the host for logic that can move, or a stated reason a test cannot exist off-device. ";
plan += "Verification commands are only `just test` and, for firmware-only moves, `just build`. Do not tell the agent to flash. ";
plan += "Checkpoints after every 2 or 3 tasks. Risks table. Open questions. ";
plan += "3. " + root + "/tasks/todo.md — the same tasks as a checkbox list, plus checkpoints. ";
plan += "Order the structural work like this unless the skeptic dropped a step: ";
plan += "keep lib/ hardware-free; split AppConfig.h by reason to change without changing constant values; ";
plan += "move WiFi station out of TcpFrameSender only if the skeptic kept that split; ";
plan += "leave framing calls on frame_protocol::; leave CameraFrame, CameraPins, and LatestFrameSlot alone unless the skeptic kept a specific move; ";
plan += "leave main.cpp as the composition root unless a task body is a second policy. ";
plan += "Each implementing task must say: behavior-preserving, no pin change, no wire change, no new dependency. ";
plan += "If tasks/plan.md or tasks/todo.md already exist with unchecked tasks, do not overwrite them. Write tasks/REVIEW-new.md and stop after saying the conflict. ";

let plan_result = agent(plan, #{ label: "plan", capability_mode: "read-write" });
if plan_result == () || !plan_result.success {
    complete(#{ summary: "plan agent failed", notes: notes });
}

complete(#{
    summary: "structure review written",
    review: root + "/tasks/REVIEW.md",
    plan: root + "/tasks/plan.md",
    todo: root + "/tasks/todo.md",
    notes: notes,
});

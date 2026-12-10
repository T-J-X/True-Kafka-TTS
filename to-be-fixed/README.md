# To be fixed

Open items left after the glass UI pass. Most important first. Each has where to look and what "done" means.

## 1. Installer: live install log (not built)

The installer still shows its old progress view. Wanted: a console inside the installer that shows every line
of the install as it happens.

- Where: `install/installer-ui.ps1` (the progress panel and the 150 ms timer that tails
  `%LOCALAPPDATA%\KafkaTTS\install-live.log`).
- Wanted:
  - one scrolling log box that follows the tail, with Copy and Open log buttons;
  - pip / download progress lines that end in a carriage return update in place instead of vanishing;
  - lines from `server.log`, `qwen.log`, `bridge.log` and `tray.log` shown as they appear, each with its source;
  - a clear done state and a clear failed state;
  - a confirm prompt if the window is closed mid-install.
- Do not change how `install.ps1` is started: same command line, log path and exit codes.
- The CI screenshot hook already asks for `KAFKA_UI_PANEL=progress|done|failed`
  (`install/tests/ui_checks.ps1`), but the installer ignores it. So the `installer-progress`, `installer-done`
  and `installer-failed` renders all show the setup form. Done means those three renders show the real panels.

## 2. Installer and Downloader: only half moved to the new look

They now use the shared kit buttons, fields, window buttons and type scale. Their layout is still the old one.

- `install/installer-ui.ps1`:
  - the eyebrow pill `INSTALLER · SPOKEN PLAYERS SAPI-5` (line ~809) should become a plain `KTextLabel` caption;
  - the cards still have the old rainbow gradient rims instead of `KCard`;
  - "Auto-Download Mode" / "Offline Kit Ready" badge copy (line 63).
- `install/download-ui.ps1`:
  - the same eyebrow pill (line ~871);
  - the step chips (`01 PROBE` ... `05 UNPACK`) are boxed chips, but should be the step rail (a top rule per
    step: to do / current magenta / done green with a tick);
  - the progress bar should be the thread with the diamond needle node, like Voice Studio.
- Check against Voice Studio (`install/helper-ui.ps1`), which is the finished reference.

## 3. Setup Guide: alignment pass not done

`install/tutorial.html` was rebuilt and looks good. But its review-and-fix round never ran, and it was not lined
up with the Windows kit.

- Remove the `//` separators: `POWERED BY QWEN 1.7B TTS // CUSTOM RUST SAPI-5 BRIDGE` (line ~815),
  `GitHub // T-J-X` (~834), `ONLINE // GPU` (~1550).
- Remove the eyebrow pills with dots at the top of the hero.
- Use the same button sizes, radii and colours as the Windows kit (`KIT:BEGIN` ... `KIT:END` in any of the three
  `.ps1` screens).
- Check: `node tools/shot_tutorial.js` must exit 0 and its screenshots must look right
  (they go to `.ui-shots/tutorial/`).

## 4. Voice Studio: not independently reviewed

`install/helper-ui.ps1` was rebuilt, it renders on Windows CI and it passes the design lint. Its separate code
review (runtime correctness) and design review never ran. Things to try by hand on a real PC:

- hover, press and keyboard focus on every button;
- all three tabs;
- the chat (send a line, then Up for history, Esc to stop);
- name editing;
- the ring colours in the ready, fallback and offline states.

Small leftovers:

- The `Theme*` brushes and `Set-ThemeBrush` stay after the light theme was removed. They are harmless and all
  point to the dark kit values, but could be simplified.
- A comment inside the shared kit block still mentions "dark and light glass" (line ~210 in all three
  screens). The block must stay identical in all three files: there is a test for that.

## 5. Supervisor fix: confirm on Windows CI

`server/kafkatts/supervisor.py` (`_relay`): when the Qwen worker had just been killed, Windows could reset the
connection while the line was handed over. That was misread as "the bridge hung up", the line was dropped and
the caller waited forever. This was the `test_a_killed_worker_is_replaced_and_lines_go_on` timeout on
`bridge-windows`. It is fixed, with a new test
(`test_a_worker_that_resets_while_taking_a_line_does_not_leave_the_caller_waiting`).

- After the fix, `bridge-windows` passed on both runs of `3685acc`.
- Keep an eye on the next few runs. If the kill test times out again, the next suspect is the worker restart
  taking longer than 30 s on a slow runner.
- Also on that commit, `bridge-linux` failed once before any test ran: the runner image had no Ubuntu
  `universe` source, so `apt-get` could not find `gcc-mingw-w64-x86-64`. The same commit passed on the other
  run. `.github/workflows/bridge.yml` now adds `universe` and retries the install. Confirm it stays green.

## 6. Not tested on a real PC

Everything above was checked with:

- the text lint (`install/tests/test_ui_design.py`);
- CI renders on a GitHub Windows runner (`install/tests/ui_checks.ps1`, view them with `python3 tools/ui_shots.py`);
- the unit tests.

Nobody has yet run a full real install with the new screens. Do one full install, open Voice Studio and the
Setup Guide, and speak a line in WoW before you ship.

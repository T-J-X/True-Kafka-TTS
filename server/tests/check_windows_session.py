"""Windows CI: the logon session id and boot time that let signing out or restarting the PC reset the
server's record of failed loads (kafkatts.httpd.earlier_failed_tries)."""
import subprocess
import sys
import time
from pathlib import Path

server = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(server))
from kafkatts.httpd import windows_session  # noqa: E402

logon, boot = windows_session()
other = subprocess.run(
    [sys.executable, "-c", "import sys; sys.path.insert(0, sys.argv[1]); "
     "from kafkatts.httpd import windows_session; print(windows_session()[0])", str(server)],
    capture_output=True, text=True, check=True).stdout.strip()
print(f"logon session {logon!r} (another process: {other!r}), booted {time.ctime(boot) if boot else None}")
assert logon and logon == other, "no logon session id, or another process of the same logon has another"
assert boot is not None and 0 < time.time() - boot < 60 * 86400, "no boot time"
print("logon session and boot time: ok")

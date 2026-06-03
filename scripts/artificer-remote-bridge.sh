#!/bin/sh

case "${1-}" in
--help|--usage|-h)
  cat <<'USAGE'
Usage: artificer-remote-bridge.sh ACTION [ARGS...]

Actions:
  status
  enable
  disable
  restart
  set KEY VALUE
  install-tor

Settings:
  bind_host 127.0.0.1|0.0.0.0
  port 8765
  tor_enabled 0|1
  allow_execute 0|1
  allow_self_actuation 0|1
USAGE
  exit 0
  ;;
esac

set -eu

BASE_PATH="/opt/homebrew/bin:/opt/homebrew/sbin:/opt/pkg/bin:/opt/pkg/sbin:/usr/local/bin:/usr/local/sbin:/usr/bin:/bin:/usr/sbin:/sbin"
PATH="$BASE_PATH${PATH:+:$PATH}"
export PATH

action=${1-}
shift || true

home=${HOME:?}
script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
backend_script=${ARTIFICER_NATIVE_BACKEND:-"$script_dir/artificer-native-backend.sh"}
config_dir="${XDG_CONFIG_HOME:-"$home/.config"}/artificer"
state_dir="${XDG_STATE_HOME:-"$home/.local/state"}/artificer-native/remote-bridge"
prefs_file="$config_dir/remote-bridge.env"
pid_file="$state_dir/remote-bridge.pid"
server_script="$state_dir/remote-bridge-server.py"
tor_pid_file="$state_dir/tor.pid"
torrc_file="$state_dir/torrc"
token_file="$state_dir/pairing-token"
nl='
'

reject_line_breaks() {
  rlb_value=${1-}
  rlb_label=${2-value}
  case "$rlb_value" in
    *"$nl"*) printf '%s\n' "artificer-remote-bridge: $rlb_label must not contain line breaks" >&2; exit 2 ;;
  esac
}

json_escape() {
  python3 - "$1" <<'PY'
import json
import sys
print(json.dumps(sys.argv[1] if len(sys.argv) > 1 else ""))
PY
}

read_pref() {
  key=$1
  [ -f "$prefs_file" ] || return 1
  awk -F= -v wanted="$key" '$1 == wanted { print substr($0, index($0, "=") + 1); found = 1 } END { exit found ? 0 : 1 }' "$prefs_file"
}

write_pref() {
  key=$1
  value=$2
  reject_line_breaks "$key" "setting key"
  reject_line_breaks "$value" "setting value"
  case "$key" in
    bind_host)
      case "$value" in 127.0.0.1|0.0.0.0) ;; *) printf '%s\n' "artificer-remote-bridge: bind_host must be 127.0.0.1 or 0.0.0.0" >&2; exit 2 ;; esac
      ;;
    port)
      case "$value" in *[!0-9]*|"") printf '%s\n' "artificer-remote-bridge: port must be numeric" >&2; exit 2 ;; esac
      ;;
    tor_enabled|allow_execute|allow_self_actuation)
      case "$value" in 0|1|true|false|yes|no|on|off) value=$(bool_value "$value") ;; *) printf '%s\n' "artificer-remote-bridge: $key must be boolean" >&2; exit 2 ;; esac
      ;;
    *) printf '%s\n' "artificer-remote-bridge: unsupported setting key" >&2; exit 2 ;;
  esac
  mkdir -p "$config_dir"
  tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-remote-bridge-prefs.XXXXXX")
  if [ -f "$prefs_file" ]; then
    awk -F= -v wanted="$key" '$1 != wanted' "$prefs_file" >"$tmp_file"
  fi
  printf '%s=%s\n' "$key" "$value" >>"$tmp_file"
  mv "$tmp_file" "$prefs_file"
}

bool_value() {
  case "$1" in
    1|true|yes|on) printf '%s\n' 1 ;;
    0|false|no|off) printf '%s\n' 0 ;;
    *) return 1 ;;
  esac
}

pref_or_default() {
  key=$1
  default=$2
  read_pref "$key" 2>/dev/null || printf '%s\n' "$default"
}

ensure_token() {
  mkdir -p "$state_dir"
  if [ ! -s "$token_file" ]; then
    if command -v openssl >/dev/null 2>&1; then
      openssl rand -hex 18 >"$token_file"
    else
      python3 - <<'PY' >"$token_file"
import secrets
print(secrets.token_hex(18))
PY
    fi
    chmod 600 "$token_file"
  fi
}

process_alive() {
  pid=${1-}
  [ -n "$pid" ] || return 1
  kill -0 "$pid" >/dev/null 2>&1
}

current_pid() {
  [ -f "$pid_file" ] || return 1
  sed -n '1p' "$pid_file"
}

tor_pid() {
  [ -f "$tor_pid_file" ] || return 1
  sed -n '1p' "$tor_pid_file"
}

tor_command() {
  command -v tor 2>/dev/null || return 1
}

tor_version() {
  tor_version_cmd=${1-}
  [ -n "$tor_version_cmd" ] || return 1
  "$tor_version_cmd" --version 2>/dev/null | sed -n '1p'
}

spawn_detached() {
  spawn_detached_log=${1-}
  shift
  python3 - "$spawn_detached_log" "$@" <<'PY'
import os
import subprocess
import sys

if len(sys.argv) < 3:
    sys.exit(2)

log_path = sys.argv[1]
cmd = sys.argv[2:]
stdin = open(os.devnull, "rb")
stdout = open(os.devnull, "ab")
stderr = open(log_path, "ab") if log_path else stdout
proc = subprocess.Popen(
    cmd,
    stdin=stdin,
    stdout=stdout,
    stderr=stderr,
    close_fds=True,
    start_new_session=True,
)
print(proc.pid)
PY
}

local_ip() {
  if command -v ipconfig >/dev/null 2>&1; then
    ipconfig getifaddr en0 2>/dev/null && return 0
    ipconfig getifaddr en1 2>/dev/null && return 0
  fi
  if command -v hostname >/dev/null 2>&1; then
    hostname -I 2>/dev/null | awk '{print $1}' && return 0
  fi
  printf '%s\n' ""
}

write_server() {
  mkdir -p "$state_dir"
  cat >"$server_script" <<'PY'
import json
import mimetypes
import os
import subprocess
import sys
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

backend = os.environ["ARTIFICER_REMOTE_BACKEND"]
web_root = os.environ["ARTIFICER_REMOTE_WEB_ROOT"]
cgi_script = os.path.join(web_root, "cgi", "artificer-api")
token = os.environ["ARTIFICER_REMOTE_TOKEN"]
data_root = os.environ.get("ARTIFICER_REMOTE_DATA_ROOT", "")
state_workspace_limit = os.environ.get("ARTIFICER_REMOTE_STATE_WORKSPACE_LIMIT", "")
state_conversation_limit = os.environ.get("ARTIFICER_REMOTE_STATE_CONVERSATION_LIMIT", "")
allow_execute = os.environ.get("ARTIFICER_REMOTE_ALLOW_EXECUTE") == "1"
allow_self = os.environ.get("ARTIFICER_REMOTE_ALLOW_SELF_ACTUATION") == "1"

def run_backend(args):
    env = os.environ.copy()
    if data_root:
        env["ARTIFICER_DATA_ROOT"] = data_root
    proc = subprocess.run([backend] + args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=env, check=False)
    text = proc.stdout.strip()
    if proc.returncode != 0:
        raise RuntimeError(text or "backend action failed")
    return text or "{}"

def visible_projects(payload):
    projects = payload.get("projects", [])
    if not isinstance(projects, list):
        return []
    return projects

def read_line(path, default=""):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as handle:
            line = handle.readline().rstrip("\r\n")
    except OSError:
        return default
    return line if line != "" else default

def workspaces_dir():
    if not data_root:
        return ""
    return os.path.join(data_root, "workspaces")

def direct_projects():
    root = workspaces_dir()
    projects = []
    try:
        workspace_ids = sorted(os.listdir(root))
    except OSError:
        workspace_ids = []
    for workspace_id in workspace_ids:
        ws_dir = os.path.join(root, workspace_id)
        if not os.path.isdir(ws_dir):
            continue
        path = read_line(os.path.join(ws_dir, "path"), "")
        conv_parent = os.path.join(ws_dir, "conversations")
        try:
            session_count = sum(
                1 for name in os.listdir(conv_parent)
                if os.path.isdir(os.path.join(conv_parent, name))
            )
        except OSError:
            session_count = 0
        projects.append({
            "id": workspace_id,
            "name": read_line(os.path.join(ws_dir, "name"), workspace_id),
            "path": path,
            "path_exists": 1 if path and os.path.isdir(path) else 0,
            "session_count": session_count,
        })
    return projects

def queue_summary(conv_dir):
    queue_dir = os.path.join(conv_dir, "queue")
    last_status = read_line(os.path.join(queue_dir, "last_status"), "")
    first_id = read_line(os.path.join(queue_dir, "running.id"), "")
    running_file = os.path.join(queue_dir, "running.txt")
    running = 1 if first_id else 0
    if not running:
        try:
            running = 1 if os.path.getsize(running_file) > 0 else 0
        except OSError:
            running = 0
    done = 1 if running == 0 and last_status == "done" else 0
    return {
        "pending": 0,
        "running": running,
        "done": done,
        "first_id": first_id,
        "last_status": last_status,
    }

def direct_sessions():
    root = workspaces_dir()
    sessions = []
    try:
        workspace_ids = sorted(os.listdir(root))
    except OSError:
        workspace_ids = []
    for workspace_id in workspace_ids:
        conv_parent = os.path.join(root, workspace_id, "conversations")
        try:
            conversation_ids = sorted(os.listdir(conv_parent))
        except OSError:
            continue
        for conversation_id in conversation_ids:
            conv_dir = os.path.join(conv_parent, conversation_id)
            if not os.path.isdir(conv_dir):
                continue
            sessions.append({
                "id": conversation_id,
                "workspace_id": workspace_id,
                "title": read_line(os.path.join(conv_dir, "title"), "Conversation"),
                "model": read_line(os.path.join(conv_dir, "model"), ""),
                "created": read_line(os.path.join(conv_dir, "created"), "0"),
                "updated": read_line(os.path.join(conv_dir, "updated"), "0"),
                "queue": queue_summary(conv_dir),
            })
    return sessions

class Handler(BaseHTTPRequestHandler):
    server_version = "ArtificerRemoteBridge/0.1"

    def log_message(self, fmt, *args):
        return

    def authed(self):
        return self.headers.get("X-Artificer-Remote-Token", "") == token

    def write_json(self, code, payload):
        body = json.dumps(payload).encode("utf-8") if not isinstance(payload, bytes) else payload
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def write_bytes(self, code, body, content_type):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def static_file_path(self, parsed):
        path = urllib.parse.unquote(parsed.path)
        if path in ("", "/"):
            path = "/pages/index.html"
        if path.endswith("/"):
            path += "index.html"
        normalized = os.path.normpath(path.lstrip("/"))
        if normalized.startswith("..") or os.path.isabs(normalized):
            return ""
        candidate = os.path.realpath(os.path.join(web_root, normalized))
        root = os.path.realpath(web_root)
        if candidate != root and not candidate.startswith(root + os.sep):
            return ""
        return candidate

    def inject_remote_token_bootstrap(self, body):
        marker = b"</head>"
        if marker not in body:
            return body
        snippet = b"""<script>
(function () {
  try {
    var params = new URLSearchParams(window.location.search || "");
    var token = params.get("token") || params.get("artificer_remote_token") || "";
    if (token) {
      window.localStorage.setItem("artificerRemoteToken", token);
      window.history.replaceState(null, "", window.location.pathname + window.location.hash);
    }
    window.ARTIFICER_REMOTE_TOKEN = window.localStorage.getItem("artificerRemoteToken") || "";
  } catch (_err) {
    window.ARTIFICER_REMOTE_TOKEN = "";
  }
})();
</script>
"""
        return body.replace(marker, snippet + marker, 1)

    def serve_static(self, parsed):
        path = self.static_file_path(parsed)
        if not path or not os.path.isfile(path):
            self.write_json(404, {"success": False, "error": "not found"})
            return
        with open(path, "rb") as handle:
            body = handle.read()
        content_type = mimetypes.guess_type(path)[0] or "application/octet-stream"
        if path.endswith(".html"):
            body = self.inject_remote_token_bootstrap(body)
            content_type = "text/html; charset=utf-8"
        self.write_bytes(200, body, content_type)

    def run_cgi(self, method, parsed, body):
        env = os.environ.copy()
        env.update({
            "REQUEST_METHOD": method,
            "QUERY_STRING": parsed.query if method == "GET" else "",
            "CONTENT_TYPE": self.headers.get("Content-Type", "") if method == "POST" else "",
            "CONTENT_LENGTH": str(len(body)) if method == "POST" else "0",
        })
        if data_root:
            env["ARTIFICER_DATA_ROOT"] = data_root
        if state_workspace_limit:
            env["ARTIFICER_STATE_WORKSPACE_LIMIT"] = state_workspace_limit
        if state_conversation_limit:
            env["ARTIFICER_STATE_CONVERSATION_LIMIT"] = state_conversation_limit
        proc = subprocess.run([cgi_script], input=body, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, check=False)
        output = proc.stdout.replace(b"\r\n", b"\n")
        if b"\n\n" in output:
            output = output.split(b"\n\n", 1)[1]
        if proc.returncode != 0:
            self.write_json(500, {"success": False, "error": output.decode("utf-8", "replace").strip()})
            return
        self.write_bytes(200, output.strip() or b"{}", "application/json; charset=utf-8")

    def backend_json(self, args):
        return json.loads(run_backend(args))

    def require_auth(self):
        if self.authed():
            return True
        self.write_json(401, {"success": False, "error": "pairing token required"})
        return False

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/status":
            self.write_json(200, {"success": True, "bridge": "ready"})
            return
        if parsed.path == "/cgi/artificer-api":
            if not self.require_auth():
                return
            self.run_cgi("GET", parsed, b"")
            return
        if parsed.path.startswith("/pages/") or parsed.path.startswith("/static/") or parsed.path in ("", "/"):
            self.serve_static(parsed)
            return
        if not self.require_auth():
            return
        params = urllib.parse.parse_qs(parsed.query)
        try:
            if parsed.path == "/health":
                self.write_json(200, self.backend_json(["health"]))
            elif parsed.path == "/projects":
                self.write_json(200, {"success": True, "api_version": "v1", "projects": direct_projects()})
            elif parsed.path == "/tree":
                health = self.backend_json(["health"])
                sessions_payload = {"sessions": direct_sessions()}
                sessions_by_workspace = {}
                for session in sessions_payload.get("sessions", []):
                    workspace_id = str(session.get("workspace_id", ""))
                    if not workspace_id:
                        continue
                    sessions_by_workspace.setdefault(workspace_id, []).append(session)
                projects = direct_projects()
                for project in projects:
                    workspace_id = str(project.get("id", ""))
                    project["sessions"] = sessions_by_workspace.get(workspace_id, [])
                self.write_json(200, {"success": True, "runtime": health.get("runtime", {}), "projects": projects})
            elif parsed.path == "/sessions":
                workspace_id = params.get("workspace_id", [""])[0]
                self.write_json(200, self.backend_json(["sessions", workspace_id]))
            elif parsed.path == "/session":
                workspace_id = params.get("workspace_id", [""])[0]
                conversation_id = params.get("conversation_id", [""])[0]
                self.write_json(200, self.backend_json(["session", workspace_id, conversation_id]))
            else:
                self.write_json(404, {"success": False, "error": "unknown endpoint"})
        except Exception as exc:
            self.write_json(500, {"success": False, "error": str(exc)})

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        if not self.require_auth():
            return
        length = int(self.headers.get("Content-Length", "0") or "0")
        body = self.rfile.read(length)
        if parsed.path == "/cgi/artificer-api":
            self.run_cgi("POST", parsed, body)
            return
        try:
            payload = json.loads(body.decode("utf-8") or "{}")
            if parsed.path != "/message":
                self.write_json(404, {"success": False, "error": "unknown endpoint"})
                return
            prompt = str(payload.get("prompt", "")).strip()
            if not prompt:
                self.write_json(400, {"success": False, "error": "prompt is required"})
                return
            workspace_id = str(payload.get("workspace_id", ""))
            conversation_id = str(payload.get("conversation_id", ""))
            command_mode = "ask-some"
            self_actuation = "0"
            if allow_execute:
                command_mode = "all"
            if allow_self:
                self_actuation = "1"
            message = self.backend_json([
                "session-message",
                workspace_id,
                conversation_id,
                prompt,
                "auto",
                "auto",
                command_mode,
                "default",
                "1",
                "2",
                "0",
                self_actuation,
                "",
            ])
            if payload.get("run_after", False):
                self.backend_json(["session-run-next", workspace_id, conversation_id])
            self.write_json(200, {"success": True, "message": message})
        except Exception as exc:
            self.write_json(500, {"success": False, "error": str(exc)})

host = os.environ.get("ARTIFICER_REMOTE_HOST", "127.0.0.1")
port = int(os.environ.get("ARTIFICER_REMOTE_PORT", "8765"))
ThreadingHTTPServer((host, port), Handler).serve_forever()
PY
  chmod 700 "$server_script"
}

start_tor_if_needed() {
  tor_enabled=$(pref_or_default tor_enabled 0)
  [ "$tor_enabled" = 1 ] || return 0
  tor_cmd=$(tor_command 2>/dev/null || true)
  [ -n "$tor_cmd" ] || return 0
  if pid=$(tor_pid 2>/dev/null) && process_alive "$pid"; then
    return 0
  fi
  port=$(pref_or_default port 8765)
  hidden_service_dir="$state_dir/tor-hidden-service"
  mkdir -p "$hidden_service_dir"
  chmod 700 "$hidden_service_dir"
  cat >"$torrc_file" <<TORRC
DataDirectory $state_dir/tor-data
HiddenServiceDir $hidden_service_dir
HiddenServicePort 80 127.0.0.1:$port
SocksPort 0
Log notice file $state_dir/tor.log
TORRC
  spawn_detached "$state_dir/tor-launch.log" "$tor_cmd" -f "$torrc_file" >"$tor_pid_file"
}

stop_tor() {
  if pid=$(tor_pid 2>/dev/null) && process_alive "$pid"; then
    kill "$pid" >/dev/null 2>&1 || true
  fi
  rm -f "$tor_pid_file"
}

start_bridge() {
  ensure_token
  if pid=$(current_pid 2>/dev/null) && process_alive "$pid"; then
    start_tor_if_needed
    return 0
  fi
  write_server
  bind_host=$(pref_or_default bind_host 127.0.0.1)
  port=$(pref_or_default port 8765)
  allow_execute=$(pref_or_default allow_execute 0)
  allow_self_actuation=$(pref_or_default allow_self_actuation 0)
  data_root=${ARTIFICER_DATA_ROOT:-${XDG_STATE_HOME:-"$home/.local/state"}/artificer}
  state_workspace_limit=${ARTIFICER_REMOTE_STATE_WORKSPACE_LIMIT:-$(pref_or_default state_workspace_limit 0)}
  state_conversation_limit=${ARTIFICER_REMOTE_STATE_CONVERSATION_LIMIT:-$(pref_or_default state_conversation_limit 50)}
  (
    ARTIFICER_REMOTE_BACKEND="$backend_script"
    ARTIFICER_REMOTE_WEB_ROOT="$(CDPATH= cd -- "$script_dir/../hosted-web" && pwd -P)"
    ARTIFICER_REMOTE_TOKEN="$(cat "$token_file")"
    ARTIFICER_REMOTE_DATA_ROOT="$data_root"
    ARTIFICER_REMOTE_STATE_WORKSPACE_LIMIT="$state_workspace_limit"
    ARTIFICER_REMOTE_STATE_CONVERSATION_LIMIT="$state_conversation_limit"
    ARTIFICER_REMOTE_HOST="$bind_host"
    ARTIFICER_REMOTE_PORT="$port"
    ARTIFICER_REMOTE_ALLOW_EXECUTE="$allow_execute"
    ARTIFICER_REMOTE_ALLOW_SELF_ACTUATION="$allow_self_actuation"
    export ARTIFICER_REMOTE_BACKEND ARTIFICER_REMOTE_WEB_ROOT ARTIFICER_REMOTE_TOKEN ARTIFICER_REMOTE_DATA_ROOT ARTIFICER_REMOTE_STATE_WORKSPACE_LIMIT ARTIFICER_REMOTE_STATE_CONVERSATION_LIMIT ARTIFICER_REMOTE_HOST ARTIFICER_REMOTE_PORT ARTIFICER_REMOTE_ALLOW_EXECUTE ARTIFICER_REMOTE_ALLOW_SELF_ACTUATION
    spawn_detached "$state_dir/remote-bridge.log" python3 "$server_script"
  ) >"$pid_file"
  start_tor_if_needed
}

stop_bridge() {
  if pid=$(current_pid 2>/dev/null) && process_alive "$pid"; then
    kill "$pid" >/dev/null 2>&1 || true
  fi
  rm -f "$pid_file"
  stop_tor
}

install_tor() {
  tor_cmd=$(tor_command 2>/dev/null || true)
  if [ -n "$tor_cmd" ]; then
    printf '{"success":true,"installed":true,"method":"existing","tor_path":%s,"tor_version":%s}\n' \
      "$(json_escape "$tor_cmd")" \
      "$(json_escape "$(tor_version "$tor_cmd" 2>/dev/null || printf '')")"
    return 0
  fi
  if command -v brew >/dev/null 2>&1; then
    brew install tor >/dev/null
    tor_cmd=$(tor_command 2>/dev/null || true)
    if [ -n "$tor_cmd" ]; then
      printf '{"success":true,"installed":true,"method":"brew","tor_path":%s,"tor_version":%s}\n' \
        "$(json_escape "$tor_cmd")" \
        "$(json_escape "$(tor_version "$tor_cmd" 2>/dev/null || printf '')")"
      return 0
    fi
    printf '{"success":false,"installed":false,"error":"Homebrew finished but tor is still not visible on PATH."}\n'
    return 0
  fi
  printf '{"success":false,"installed":false,"error":"Tor is not installed and no supported package manager was found."}\n'
}

status_json() {
  ensure_token
  bind_host=$(pref_or_default bind_host 127.0.0.1)
  port=$(pref_or_default port 8765)
  tor_enabled=$(pref_or_default tor_enabled 0)
  tor_cmd=$(tor_command 2>/dev/null || true)
  tor_installed=false
  tor_path=""
  tor_version_value=""
  if [ -n "$tor_cmd" ]; then
    tor_installed=true
    tor_path=$tor_cmd
    tor_version_value=$(tor_version "$tor_cmd" 2>/dev/null || printf '')
  fi
  allow_execute=$(pref_or_default allow_execute 0)
  allow_self_actuation=$(pref_or_default allow_self_actuation 0)
  running=false
  pid=""
  if pid=$(current_pid 2>/dev/null) && process_alive "$pid"; then
    running=true
  else
    pid=""
  fi
  tor_running=false
  tor_address=""
  if tor_pid_value=$(tor_pid 2>/dev/null) && process_alive "$tor_pid_value"; then
    tor_running=true
  fi
  if [ -f "$state_dir/tor-hidden-service/hostname" ]; then
    tor_address=$(sed -n '1p' "$state_dir/tor-hidden-service/hostname")
  fi
  ip=$(local_ip 2>/dev/null || printf '')
  lan_url=""
  if [ "$bind_host" = "0.0.0.0" ] && [ -n "$ip" ]; then
    lan_url="http://$ip:$port"
  fi
  printf '{"success":true,"enabled":%s,"running":%s,"pid":%s,"bind_host":%s,"port":%s,"local_url":%s,"lan_url":%s,"tor_enabled":%s,"tor_installed":%s,"tor_running":%s,"tor_address":%s,"tor_path":%s,"tor_version":%s,"pairing_token":%s,"allow_execute":%s,"allow_self_actuation":%s,"config_file":%s,"state_dir":%s}\n' \
    "$running" \
    "$running" \
    "$(json_escape "$pid")" \
    "$(json_escape "$bind_host")" \
    "$(json_escape "$port")" \
    "$(json_escape "http://127.0.0.1:$port")" \
    "$(json_escape "$lan_url")" \
    "$([ "$tor_enabled" = 1 ] && printf true || printf false)" \
    "$tor_installed" \
    "$tor_running" \
    "$(json_escape "$tor_address")" \
    "$(json_escape "$tor_path")" \
    "$(json_escape "$tor_version_value")" \
    "$(json_escape "$(cat "$token_file")")" \
    "$([ "$allow_execute" = 1 ] && printf true || printf false)" \
    "$([ "$allow_self_actuation" = 1 ] && printf true || printf false)" \
    "$(json_escape "$prefs_file")" \
    "$(json_escape "$state_dir")"
}

case "$action" in
  status|"")
    status_json
    ;;
  enable)
    start_bridge
    status_json
    ;;
  disable)
    stop_bridge
    status_json
    ;;
  restart)
    stop_bridge
    start_bridge
    status_json
    ;;
  set)
    key=${1-}
    value=${2-}
    [ -n "$key" ] || { printf '%s\n' "artificer-remote-bridge: set requires KEY" >&2; exit 2; }
    write_pref "$key" "$value"
    status_json
    ;;
  install-tor)
    install_tor
    ;;
  *)
    printf '%s\n' "artificer-remote-bridge: unknown action: $action" >&2
    exit 2
    ;;
esac

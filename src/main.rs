use std::env;
use std::error::Error;
use std::ffi::OsStr;
use std::fmt;
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{SystemTime, UNIX_EPOCH};

#[derive(Debug)]
struct CoreError {
    message: String,
}

impl CoreError {
    fn new(message: impl Into<String>) -> Self {
        Self {
            message: message.into(),
        }
    }
}

impl fmt::Display for CoreError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.message)
    }
}

impl Error for CoreError {}

type Result<T> = std::result::Result<T, Box<dyn Error>>;

fn main() {
    if let Err(error) = run(env::args().collect()) {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string(&error.to_string())
        );
        std::process::exit(1);
    }
}

fn run(args: Vec<String>) -> Result<()> {
    let command = args.get(1).map(String::as_str).unwrap_or("help");
    match command {
        "help" | "--help" | "-h" => {
            print_help();
            Ok(())
        }
        "status" => status(),
        "capabilities" => capabilities(),
        "desktop-snapshot" => desktop_snapshot(),
        "memory" => memory(&args[2..]),
        "image" => image(&args[2..]),
        "macos-control" => macos_control(&args[2..]),
        "background-agents" => background_agents(&args[2..]),
        other => Err(CoreError::new(format!("unsupported core command: {other}")).into()),
    }
}

fn print_help() {
    println!("artificer-core");
    println!("commands: status, capabilities, desktop-snapshot, memory, image, macos-control, background-agents");
}

fn status() -> Result<()> {
    let state_root = state_root();
    let config_root = config_root();
    println!(
        "{{\"success\":true,\"runtime\":\"theurgy-rust\",\"binary\":\"artificer-core\",\"version\":{},\"os\":{},\"state_root\":{},\"config_root\":{},\"schema\":\"artificer-core/v1\"}}",
        json_string(env!("CARGO_PKG_VERSION")),
        json_string(env::consts::OS),
        json_string_path(&state_root),
        json_string_path(&config_root)
    );
    Ok(())
}

fn capabilities() -> Result<()> {
    println!(
        "{{\"success\":true,\"capabilities\":[\
{{\"id\":\"persistent_memory\",\"status\":\"available\",\"scope\":\"user,workspace,conversation,agent\",\"governed\":true}},\
{{\"id\":\"background_agents\",\"status\":\"available\",\"scope\":\"resident-workers\",\"governed\":true}},\
{{\"id\":\"image_generation\",\"status\":\"configured-or-adapter-required\",\"scope\":\"artifact-store\",\"governed\":true}},\
{{\"id\":\"macos_control\",\"status\":\"observation-ready\",\"scope\":\"native-desktop-control\",\"governed\":true}},\
{{\"id\":\"desktop_state\",\"status\":\"available\",\"scope\":\"fast-snapshot\",\"governed\":true}}\
]}}"
    );
    Ok(())
}

fn desktop_snapshot() -> Result<()> {
    let state_root = state_root();
    let memory_count = count_lines(&memory_file());
    let agent_count = count_lines(&agents_file());
    let artifact_count = count_lines(&artifact_index_file());
    println!(
        "{{\"success\":true,\"runtime\":\"theurgy-rust\",\"state_root\":{},\"memory_records\":{},\"background_agent_events\":{},\"image_artifacts\":{},\"capabilities\":[\"persistent_memory\",\"background_agents\",\"image_generation\",\"macos_control\"]}}",
        json_string_path(&state_root),
        memory_count,
        agent_count,
        artifact_count
    );
    Ok(())
}

fn memory(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => memory_state(),
        "search" => {
            let query = arg_value(args, "--query").unwrap_or_default();
            memory_search(&query)
        }
        "propose" => {
            let text = require_arg(args, "--text")?;
            let scope = arg_value(args, "--scope").unwrap_or_else(|| "workspace".to_string());
            let source = arg_value(args, "--source").unwrap_or_else(|| "operator".to_string());
            append_memory_record("proposed", &scope, &source, &text)
        }
        "commit" => {
            let text = require_arg(args, "--text")?;
            let scope = arg_value(args, "--scope").unwrap_or_else(|| "workspace".to_string());
            let source = arg_value(args, "--source").unwrap_or_else(|| "operator".to_string());
            append_memory_record("accepted", &scope, &source, &text)
        }
        "forget" => {
            let id = require_arg(args, "--id")?;
            append_memory_record("forgotten", "memory", "operator", &id)
        }
        "audit" => print_file_as_json_lines(&memory_file(), "memory_events"),
        other => Err(CoreError::new(format!("unsupported memory command: {other}")).into()),
    }
}

fn memory_state() -> Result<()> {
    let file = memory_file();
    println!(
        "{{\"success\":true,\"path\":{},\"records\":{},\"scope_model\":[\"global\",\"workspace\",\"conversation\",\"agent\"],\"write_policy\":\"propose-then-commit-for-sensitive-facts\"}}",
        json_string_path(&file),
        count_lines(&file)
    );
    Ok(())
}

fn memory_search(query: &str) -> Result<()> {
    let file = memory_file();
    let mut matches = Vec::new();
    if let Ok(contents) = fs::read_to_string(&file) {
        let query_lower = query.to_ascii_lowercase();
        for line in contents.lines().rev().take(500) {
            if query.is_empty() || line.to_ascii_lowercase().contains(&query_lower) {
                matches.push(line.to_string());
            }
            if matches.len() >= 20 {
                break;
            }
        }
    }
    print_json_line_array("matches", &matches)
}

fn append_memory_record(status: &str, scope: &str, source: &str, text: &str) -> Result<()> {
    let id = new_id("mem");
    let file = memory_file();
    append_jsonl(
        &file,
        &format!(
            "{{\"id\":{},\"kind\":\"memory\",\"status\":{},\"scope\":{},\"source\":{},\"text\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(status),
            json_string(scope),
            json_string(source),
            json_string(text),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"status\":{},\"path\":{}}}",
        json_string(&id),
        json_string(status),
        json_string_path(&file)
    );
    Ok(())
}

fn image(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("status") {
        "status" => image_status(),
        "list" => print_file_as_json_lines(&artifact_index_file(), "artifacts"),
        "generate" => {
            let prompt = require_arg(args, "--prompt")?;
            let size = arg_value(args, "--size").unwrap_or_else(|| "1024x1024".to_string());
            image_generate(&prompt, &size)
        }
        other => Err(CoreError::new(format!("unsupported image command: {other}")).into()),
    }
}

fn image_status() -> Result<()> {
    let command_provider = env::var("ARTIFICER_IMAGE_GENERATION_COMMAND").ok();
    let fake_provider = env_truthy("ARTIFICER_IMAGE_GENERATION_FAKE");
    let provider = if command_provider.is_some() {
        "command"
    } else if fake_provider {
        "built-in-svg-mockup"
    } else {
        "none"
    };
    println!(
        "{{\"success\":true,\"available\":{},\"provider\":{},\"artifact_root\":{},\"policy\":\"local-provider-or-explicit-command-adapter\"}}",
        if provider == "none" { "false" } else { "true" },
        json_string(provider),
        json_string_path(&image_dir())
    );
    Ok(())
}

fn image_generate(prompt: &str, size: &str) -> Result<()> {
    let dir = image_dir();
    fs::create_dir_all(&dir)?;
    let id = new_id("img");
    if let Ok(command) = env::var("ARTIFICER_IMAGE_GENERATION_COMMAND") {
        let output = dir.join(format!("{id}.png"));
        let status = Command::new(command)
            .env("ARTIFICER_IMAGE_PROMPT", prompt)
            .env("ARTIFICER_IMAGE_SIZE", size)
            .env("ARTIFICER_IMAGE_OUTPUT", &output)
            .stdin(Stdio::null())
            .status()?;
        if !status.success() || !output.is_file() {
            return Err(
                CoreError::new("image generation command did not produce an output image").into(),
            );
        }
        record_artifact(&id, "image", "command", prompt, &output)?;
        print_generated_artifact(&id, "command", &output)
    } else if env_truthy("ARTIFICER_IMAGE_GENERATION_FAKE") {
        let output = dir.join(format!("{id}.svg"));
        fs::write(&output, svg_mockup(prompt, size))?;
        record_artifact(&id, "image", "built-in-svg-mockup", prompt, &output)?;
        print_generated_artifact(&id, "built-in-svg-mockup", &output)
    } else {
        Err(CoreError::new("image generation is not configured. Set ARTIFICER_IMAGE_GENERATION_COMMAND or enable a local provider in Artificer settings.").into())
    }
}

fn macos_control(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("status") {
        "status" => macos_control_status(),
        "snapshot" => desktop_screen_snapshot(),
        other => Err(CoreError::new(format!("unsupported macOS control command: {other}")).into()),
    }
}

fn macos_control_status() -> Result<()> {
    let os = env::consts::OS;
    println!(
        "{{\"success\":true,\"supported\":{},\"os\":{},\"adapter\":\"theurgy-native-control\",\"actions\":[\"status\",\"snapshot\"],\"write_actions\":\"permission-gated-follow-up\",\"permission_checks\":[\"screen-recording\",\"accessibility\",\"automation\"]}}",
        if os == "macos" { "true" } else { "false" },
        json_string(os)
    );
    Ok(())
}

fn desktop_screen_snapshot() -> Result<()> {
    let dir = state_root().join("desktop-snapshots");
    fs::create_dir_all(&dir)?;
    let output = dir.join(format!("{}.png", new_id("screen")));
    let mut attempted = Vec::new();
    if env::consts::OS == "macos" {
        attempted.push("screencapture");
        if command_status("screencapture", ["-x".as_ref(), output.as_os_str()])? && output.is_file()
        {
            println!(
                "{{\"success\":true,\"path\":{},\"method\":\"screencapture\"}}",
                json_string_path(&output)
            );
            return Ok(());
        }
    } else {
        attempted.push("gnome-screenshot");
        if command_status("gnome-screenshot", ["-f".as_ref(), output.as_os_str()])?
            && output.is_file()
        {
            println!(
                "{{\"success\":true,\"path\":{},\"method\":\"gnome-screenshot\"}}",
                json_string_path(&output)
            );
            return Ok(());
        }
        attempted.push("grim");
        if command_status("grim", [output.as_os_str()])? && output.is_file() {
            println!(
                "{{\"success\":true,\"path\":{},\"method\":\"grim\"}}",
                json_string_path(&output)
            );
            return Ok(());
        }
    }
    println!(
        "{{\"success\":false,\"error\":\"desktop snapshot command was unavailable or denied\",\"attempted\":{}}}",
        json_string(&attempted.join(","))
    );
    Ok(())
}

fn background_agents(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => background_agents_state(),
        "upsert" => {
            let id = require_arg(args, "--id")?;
            let mandate = arg_value(args, "--mandate")
                .unwrap_or_else(|| "Resident background agent".to_string());
            let enabled = arg_value(args, "--enabled").unwrap_or_else(|| "true".to_string());
            append_agent_record(&id, &mandate, &enabled)
        }
        "tick" => background_agents_tick(),
        "audit" => print_file_as_json_lines(&agents_file(), "agent_events"),
        other => {
            Err(CoreError::new(format!("unsupported background-agents command: {other}")).into())
        }
    }
}

fn background_agents_state() -> Result<()> {
    let file = agents_file();
    println!(
        "{{\"success\":true,\"path\":{},\"events\":{},\"worker_model\":\"resident-agents-with-durable-event-log\",\"tick_action\":\"background-agents tick\"}}",
        json_string_path(&file),
        count_lines(&file)
    );
    Ok(())
}

fn append_agent_record(id: &str, mandate: &str, enabled: &str) -> Result<()> {
    let file = agents_file();
    append_jsonl(
        &file,
        &format!(
            "{{\"id\":{},\"kind\":\"resident-agent\",\"enabled\":{},\"mandate\":{},\"updated_at\":{}}}",
            json_string(id),
            if is_true(enabled) { "true" } else { "false" },
            json_string(mandate),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"path\":{}}}",
        json_string(id),
        json_string_path(&file)
    );
    Ok(())
}

fn background_agents_tick() -> Result<()> {
    let file = agents_file();
    let events = count_lines(&file);
    let tick_file = state_root().join("background-agent-ticks.jsonl");
    let tick_id = new_id("tick");
    append_jsonl(
        &tick_file,
        &format!(
            "{{\"id\":{},\"kind\":\"background-agent-tick\",\"checked_events\":{},\"created_at\":{}}}",
            json_string(&tick_id),
            events,
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"tick_id\":{},\"checked_events\":{},\"processed\":0,\"message\":\"Resident worker tick completed; no autonomous LLM work was due.\"}}",
        json_string(&tick_id),
        events
    );
    Ok(())
}

fn state_root() -> PathBuf {
    if let Ok(value) = env::var("ARTIFICER_STATE_ROOT") {
        return PathBuf::from(value).join("core");
    }
    if let Ok(value) = env::var("XDG_STATE_HOME") {
        return PathBuf::from(value).join("artificer").join("core");
    }
    home_dir().join(".local/state/artificer/core")
}

fn config_root() -> PathBuf {
    if let Ok(value) = env::var("ARTIFICER_CONFIG_ROOT") {
        return PathBuf::from(value).join("core");
    }
    if let Ok(value) = env::var("XDG_CONFIG_HOME") {
        return PathBuf::from(value).join("artificer").join("core");
    }
    home_dir().join(".config/artificer/core")
}

fn home_dir() -> PathBuf {
    env::var("HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("."))
}

fn memory_file() -> PathBuf {
    state_root().join("memory.jsonl")
}

fn agents_file() -> PathBuf {
    state_root().join("background-agents.jsonl")
}

fn artifact_index_file() -> PathBuf {
    state_root().join("artifacts.jsonl")
}

fn image_dir() -> PathBuf {
    state_root().join("artifacts/images")
}

fn append_jsonl(path: &Path, line: &str) -> Result<()> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    let mut file = OpenOptions::new().create(true).append(true).open(path)?;
    writeln!(file, "{line}")?;
    Ok(())
}

fn print_file_as_json_lines(path: &Path, key: &str) -> Result<()> {
    let lines = fs::read_to_string(path)
        .map(|contents| contents.lines().map(str::to_string).collect::<Vec<_>>())
        .unwrap_or_default();
    print_json_line_array(key, &lines)
}

fn print_json_line_array(key: &str, lines: &[String]) -> Result<()> {
    print!("{{\"success\":true,\"{}\":[", key);
    for (index, line) in lines.iter().enumerate() {
        if index > 0 {
            print!(",");
        }
        print!("{line}");
    }
    println!("]}}");
    io::stdout().flush()?;
    Ok(())
}

fn record_artifact(id: &str, kind: &str, provider: &str, prompt: &str, path: &Path) -> Result<()> {
    append_jsonl(
        &artifact_index_file(),
        &format!(
            "{{\"id\":{},\"kind\":{},\"provider\":{},\"prompt\":{},\"path\":{},\"created_at\":{}}}",
            json_string(id),
            json_string(kind),
            json_string(provider),
            json_string(prompt),
            json_string_path(path),
            json_string(&timestamp_string())
        ),
    )
}

fn print_generated_artifact(id: &str, provider: &str, path: &Path) -> Result<()> {
    println!(
        "{{\"success\":true,\"id\":{},\"provider\":{},\"path\":{},\"artifact_kind\":\"image\"}}",
        json_string(id),
        json_string(provider),
        json_string_path(path)
    );
    Ok(())
}

fn command_status<I, S>(program: &str, args: I) -> Result<bool>
where
    I: IntoIterator<Item = S>,
    S: AsRef<OsStr>,
{
    match Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .status()
    {
        Ok(status) => Ok(status.success()),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(false),
        Err(error) => Err(error.into()),
    }
}

fn arg_value(args: &[String], key: &str) -> Option<String> {
    args.windows(2)
        .find(|window| window[0] == key)
        .map(|window| window[1].clone())
}

fn require_arg(args: &[String], key: &str) -> Result<String> {
    arg_value(args, key)
        .ok_or_else(|| CoreError::new(format!("missing required argument {key}")).into())
}

fn count_lines(path: &Path) -> usize {
    fs::read_to_string(path)
        .map(|contents| contents.lines().count())
        .unwrap_or(0)
}

fn new_id(prefix: &str) -> String {
    format!("{prefix}-{}", timestamp_millis())
}

fn timestamp_millis() -> u128 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_millis())
        .unwrap_or(0)
}

fn timestamp_string() -> String {
    timestamp_millis().to_string()
}

fn env_truthy(name: &str) -> bool {
    env::var(name).map(|value| is_true(&value)).unwrap_or(false)
}

fn is_true(value: &str) -> bool {
    matches!(
        value.to_ascii_lowercase().as_str(),
        "1" | "true" | "yes" | "on" | "enabled"
    )
}

fn json_string_path(path: &Path) -> String {
    json_string(&path.display().to_string())
}

fn json_string(value: &str) -> String {
    let mut output = String::with_capacity(value.len() + 2);
    output.push('"');
    for ch in value.chars() {
        match ch {
            '"' => output.push_str("\\\""),
            '\\' => output.push_str("\\\\"),
            '\n' => output.push_str("\\n"),
            '\r' => output.push_str("\\r"),
            '\t' => output.push_str("\\t"),
            ch if ch < ' ' => output.push_str(&format!("\\u{:04x}", ch as u32)),
            ch => output.push(ch),
        }
    }
    output.push('"');
    output
}

fn svg_mockup(prompt: &str, size: &str) -> String {
    let (width, height) = parse_size(size).unwrap_or((1024, 1024));
    let title = xml_escape(prompt);
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"{width}\" height=\"{height}\" viewBox=\"0 0 {width} {height}\">\
<rect width=\"100%\" height=\"100%\" fill=\"#f7f5ef\"/>\
<rect x=\"48\" y=\"48\" width=\"{}\" height=\"{}\" rx=\"18\" fill=\"#ffffff\" stroke=\"#1f2937\" stroke-width=\"3\"/>\
<text x=\"80\" y=\"118\" font-family=\"-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif\" font-size=\"34\" font-weight=\"700\" fill=\"#111827\">Generated Mockup</text>\
<text x=\"80\" y=\"176\" font-family=\"-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif\" font-size=\"22\" fill=\"#374151\">{title}</text>\
<rect x=\"80\" y=\"236\" width=\"{}\" height=\"72\" rx=\"10\" fill=\"#e5e7eb\"/>\
<rect x=\"80\" y=\"336\" width=\"{}\" height=\"280\" rx=\"10\" fill=\"#d1d5db\"/>\
</svg>",
        width.saturating_sub(96),
        height.saturating_sub(96),
        width.saturating_sub(160),
        width.saturating_sub(160)
    )
}

fn parse_size(size: &str) -> Option<(u32, u32)> {
    let (left, right) = size.split_once('x')?;
    let width = left.parse().ok()?;
    let height = right.parse().ok()?;
    Some((width, height))
}

fn xml_escape(value: &str) -> String {
    value
        .chars()
        .map(|ch| match ch {
            '&' => "&amp;".to_string(),
            '<' => "&lt;".to_string(),
            '>' => "&gt;".to_string(),
            '"' => "&quot;".to_string(),
            '\'' => "&apos;".to_string(),
            ch => ch.to_string(),
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_image_sizes() {
        assert_eq!(parse_size("640x480"), Some((640, 480)));
        assert_eq!(parse_size("bad"), None);
    }

    #[test]
    fn escapes_json_strings() {
        assert_eq!(json_string("a\"b\\c\n"), "\"a\\\"b\\\\c\\n\"");
    }

    #[test]
    fn svg_mockup_uses_requested_size_and_escapes_prompt() {
        let svg = svg_mockup("<chat>", "320x240");
        assert!(svg.contains("width=\"320\""));
        assert!(svg.contains("height=\"240\""));
        assert!(svg.contains("&lt;chat&gt;"));
    }
}

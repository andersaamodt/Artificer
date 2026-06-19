use std::collections::{HashMap, HashSet};
use std::env;
use std::error::Error;
use std::ffi::OsStr;
use std::fmt;
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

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

#[derive(Clone, Debug)]
struct Capability {
    id: &'static str,
    name: &'static str,
    status: String,
    scope: &'static str,
    governed: bool,
    kind: &'static str,
    implementation: &'static str,
    promotion_candidate: bool,
    promotion_priority: u8,
    promotion_target: &'static str,
    health: String,
    description: &'static str,
}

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
        "startup-sidebar" => startup_sidebar(),
        "desktop-snapshot" => desktop_snapshot(),
        "run-ledger" => run_ledger(&args[2..]),
        "run-context" => run_context(&args[2..]),
        "experimental" => experimental(&args[2..]),
        "desktop-pilot" => desktop_pilot(&args[2..]),
        "verification" => verification(&args[2..]),
        "cognitive-workspace" => cognitive_workspace(&args[2..]),
        "reasoning-policy" => reasoning_policy(&args[2..]),
        "memory-evolution" => memory_evolution(&args[2..]),
        "knowledge-ingest" => knowledge_ingest(&args[2..]),
        "formal-check" => formal_check(&args[2..]),
        "run-interpretability" => run_interpretability(&args[2..]),
        "harness-evolution" => harness_evolution(&args[2..]),
        "model-faculty" => model_faculty(&args[2..]),
        "artifact-regenerator" => artifact_regenerator(&args[2..]),
        "memory" => memory(&args[2..]),
        "image" => image(&args[2..]),
        "vision" => vision(&args[2..]),
        "desktop-control" => desktop_control(&args[2..]),
        "macos-control" => desktop_control(&args[2..]),
        "background-agents" => background_agents(&args[2..]),
        other => Err(CoreError::new(format!("unsupported core command: {other}")).into()),
    }
}

fn print_help() {
    println!("artificer-core");
    println!("commands: status, capabilities, startup-sidebar, desktop-snapshot, run-ledger, run-context, experimental, desktop-pilot, verification, cognitive-workspace, reasoning-policy, memory-evolution, knowledge-ingest, formal-check, run-interpretability, harness-evolution, model-faculty, artifact-regenerator, memory, image, vision, desktop-control, macos-control, background-agents");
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
    let capabilities = capability_registry();
    let capabilities_json = capabilities
        .iter()
        .map(capability_json)
        .collect::<Vec<_>>()
        .join(",");
    println!("{{\"success\":true,\"capabilities\":[{capabilities_json}]}}");
    Ok(())
}

fn capability_registry() -> Vec<Capability> {
    let hosted_runtime_ready = repo_file_exists("hosted-web/cgi/artificer-api");
    let control_plane_ready = repo_file_exists("hosted-web/cgi/lib/runtime/40j-control-plane.sh");
    let code_context_ready =
        repo_file_exists("hosted-web/cgi/actions/control_plane_code_context.sh")
            && repo_file_exists("hosted-web/cgi/lib/runtime/intelligence_core/40e6-lsp-context.sh");
    let self_improve_ready = repo_file_exists("hosted-web/cgi/lib/10-self-improve.sh");
    let governed_kernel_ready = governed_kernel_available();
    let dictation_ready = voice_recognition_root().is_dir();

    vec![
        Capability {
            id: "persistent_memory",
            name: "Persistent memory",
            status: "available".to_string(),
            scope: "user,workspace,conversation,agent",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: "ready".to_string(),
            description: "Durable local memory records with proposal, commit, search, list, and forget operations.",
        },
        Capability {
            id: "background_agents",
            name: "Background agents",
            status: "available".to_string(),
            scope: "resident-workers",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: "ready".to_string(),
            description: "Resident worker state and tick processing for durable follow-up work.",
        },
        Capability {
            id: "image_generation",
            name: "Image generation",
            status: image_generation_status(),
            scope: "artifact-store",
            governed: true,
            kind: "core-adapter",
            implementation: "compiled-core-adapter",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: image_generation_health(),
            description: "Explicit local/provider image generation adapter with artifact storage.",
        },
        Capability {
            id: "desktop_control",
            name: "Desktop control",
            status: desktop_control_status_label(),
            scope: "native-desktop-control",
            governed: true,
            kind: "core-adapter",
            implementation: "compiled-core-provider-adapter",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: desktop_control_health(),
            description: "Audited cross-platform desktop actions through a first-class accessibility provider, with legacy native fallback only when needed.",
        },
        Capability {
            id: "vision_recognition",
            name: "Vision recognition",
            status: vision_status_label(),
            scope: "screenshot-understanding",
            governed: true,
            kind: "core-adapter",
            implementation: "compiled-core-provider-adapter",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: vision_health(),
            description: "Explicit private/cost-aware screenshot recognition provider registry for desktop verification and visual grounding.",
        },
        Capability {
            id: "desktop_state",
            name: "Desktop state",
            status: "available".to_string(),
            scope: "fast-snapshot",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: "ready".to_string(),
            description: "Fast local desktop/runtime snapshot for native UI and reasoning context.",
        },
        Capability {
            id: "desktop_pilot",
            name: "Desktop Pilot",
            status: experimental_feature_status("desktop_pilot"),
            scope: "observe-plan-act-verify",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: experimental_feature_health("desktop_pilot"),
            description: "Bounded full-system piloting layer over structured desktop control with prediction, action, evidence, and verification records.",
        },
        Capability {
            id: "verification_policy",
            name: "Verification Policy",
            status: experimental_feature_status("verification_policy"),
            scope: "prediction-evidence-records",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 1,
            promotion_target: "wire prediction and evidence records into high-risk run finalization paths",
            health: experimental_feature_health("verification_policy"),
            description: "Typed claims, expected observations, falsifiers, and verification outcomes for risky actions.",
        },
        Capability {
            id: "cognitive_workspace",
            name: "Cognitive Workspace",
            status: experimental_feature_status("cognitive_workspace"),
            scope: "workspace-blackboard",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 1,
            promotion_target: "publish concise typed hypotheses, evidence, blockers, and tool requests as run sidecars",
            health: experimental_feature_health("cognitive_workspace"),
            description: "Shared typed blackboard for operational state without leaking hidden reasoning into transcripts.",
        },
        Capability {
            id: "reasoning_policy",
            name: "Reasoning Policy",
            status: "available".to_string(),
            scope: "run-policy",
            governed: true,
            kind: "core",
            implementation: "compiled-core",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: "ready".to_string(),
            description: "Explicit fast, balanced, deep, verify, debate, formalize, and computer-pilot run policy presets.",
        },
        Capability {
            id: "governed_work_kernel",
            name: "Governed Work Kernel",
            status: if governed_kernel_ready {
                "available".to_string()
            } else {
                "external-kernel-required".to_string()
            },
            scope: "reasoning-transform-records",
            governed: true,
            kind: "external-kernel",
            implementation: "external-executable",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: if governed_kernel_ready { "ready" } else { "missing" }.to_string(),
            description: "External governed transform kernel used as a first-class local reasoning module without vendoring its implementation.",
        },
        Capability {
            id: "governed_transforms",
            name: "Governed transforms",
            status: if hosted_runtime_ready && governed_kernel_ready {
                "available".to_string()
            } else {
                "degraded".to_string()
            },
            scope: "general-reasoning",
            governed: true,
            kind: "semantic",
            implementation: "hosted-runtime-plus-external-kernel",
            promotion_candidate: true,
            promotion_priority: 4,
            promotion_target: "compile transform record projection and acceptance-gate status after semantic code context, programming workflow, and benchmark summaries",
            health: readiness_health(hosted_runtime_ready && governed_kernel_ready),
            description: "Typed reasoning transforms, durable records, acceptance gates, and humane finalization for ordinary reasoning.",
        },
        Capability {
            id: "programming_workflow",
            name: "Programming workflow",
            status: readiness_status(hosted_runtime_ready),
            scope: "plan-implement-verify",
            governed: true,
            kind: "semantic",
            implementation: "hosted-runtime",
            promotion_candidate: true,
            promotion_priority: 2,
            promotion_target: "compile workflow state normalization, phase transitions, and finalization records",
            health: readiness_health(hosted_runtime_ready),
            description: "Programming task routing, structured plans, command mediation, patch application, verification, and final summaries.",
        },
        Capability {
            id: "semantic_code_context",
            name: "Semantic code context",
            status: if code_context_ready {
                "available".to_string()
            } else {
                "adapter-missing".to_string()
            },
            scope: "workspace-code-understanding",
            governed: true,
            kind: "semantic",
            implementation: "hosted-runtime-adapter",
            promotion_candidate: true,
            promotion_priority: 1,
            promotion_target: "compile code-context request/response schema, cache index metadata, and diagnostic projection first",
            health: readiness_health(code_context_ready),
            description: "Codebase context, diagnostics, symbols, and focused evidence for programming runs.",
        },
        Capability {
            id: "self_improvement",
            name: "Self improvement",
            status: readiness_status(self_improve_ready),
            scope: "mode-runtime,benchmarks,plugins",
            governed: true,
            kind: "runtime",
            implementation: "hosted-runtime",
            promotion_candidate: true,
            promotion_priority: 5,
            promotion_target: "compile selected state projections after benchmark summaries are stable",
            health: readiness_health(self_improve_ready),
            description: "Capability benchmarks, improvement proposals, controller variants, failure taxonomy, and plugin lifecycle.",
        },
        Capability {
            id: "memory_evolution",
            name: "Memory evolution",
            status: experimental_feature_status("memory_evolution"),
            scope: "memory-projection",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 2,
            promotion_target: "add shadow consolidation, conflict handling, freshness, and benchmarked recall promotion",
            health: experimental_feature_health("memory_evolution"),
            description: "Shadow consolidation and conflict-aware projection from raw traces into active memory.",
        },
        Capability {
            id: "knowledge_graph_ingest",
            name: "Knowledge Graph Ingest",
            status: experimental_feature_status("knowledge_graph_ingest"),
            scope: "self-improve-evidence",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 2,
            promotion_target: "extract claims, evidence, methods, contradictions, and reusable mechanisms from research/source packs",
            health: experimental_feature_health("knowledge_graph_ingest"),
            description: "Self-improvement evidence faculty for turning papers, docs, and source packs into agent-native knowledge objects.",
        },
        Capability {
            id: "formal_check",
            name: "Formal Check",
            status: experimental_feature_status("formal_check"),
            scope: "invariants-and-contracts",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 3,
            promotion_target: "add narrow invariant/spec checks for shell contracts, permissions, migrations, and queue transitions",
            health: experimental_feature_health("formal_check"),
            description: "Selective formalization loop for high-risk invariants rather than broad proof attempts.",
        },
        Capability {
            id: "run_interpretability",
            name: "Run Interpretability",
            status: experimental_feature_status("run_interpretability"),
            scope: "failure-attribution",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 3,
            promotion_target: "cluster failures by perception, planning, execution, stale state, and model reasoning evidence",
            health: experimental_feature_health("run_interpretability"),
            description: "Operational attribution reports for why a run succeeded, failed, or chose a risky action.",
        },
        Capability {
            id: "harness_evolution",
            name: "Harness Evolution",
            status: experimental_feature_status("harness_evolution"),
            scope: "governed-self-improvement",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 4,
            promotion_target: "promote isolated harness candidates through proposed, trial, shadow, active, adopted, and archived states",
            health: experimental_feature_health("harness_evolution"),
            description: "Rollbackable self-improvement lane for test harness and controller improvements.",
        },
        Capability {
            id: "artifact_regenerator",
            name: "Artifact Regenerator",
            status: experimental_feature_status("artifact_regenerator"),
            scope: "whole-artifact-revision",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 5,
            promotion_target: "route whole-artifact edits to explicitly configured specialist or future diffusion-style models",
            health: experimental_feature_health("artifact_regenerator"),
            description: "Experimental slot for non-chat or specialist artifact revision models.",
        },
        Capability {
            id: "model_faculty_lab",
            name: "Model Faculty Lab",
            status: experimental_feature_status("model_faculty_lab"),
            scope: "explicit-specialist-models",
            governed: true,
            kind: "semantic",
            implementation: "compiled-core",
            promotion_candidate: true,
            promotion_priority: 5,
            promotion_target: "register transparent specialist faculties only after provider, purpose, risk, and fallback contracts are explicit",
            health: experimental_feature_health("model_faculty_lab"),
            description: "Experimental registry for explicit specialist model faculties without hidden selected-model overrides.",
        },
        Capability {
            id: "capability_benchmark",
            name: "Capability benchmark evidence",
            status: readiness_status(self_improve_ready),
            scope: "runtime-guidance",
            governed: true,
            kind: "runtime",
            implementation: "hosted-runtime",
            promotion_candidate: true,
            promotion_priority: 3,
            promotion_target: "compile benchmark summary/cache parsing and guidance profile generation",
            health: readiness_health(self_improve_ready),
            description: "Measured capability scorecards and external comparisons that guide effort, routing, and improvement priorities.",
        },
        Capability {
            id: "model_routing",
            name: "Model routing",
            status: readiness_status(hosted_runtime_ready),
            scope: "local-model-selection",
            governed: true,
            kind: "runtime",
            implementation: "hosted-runtime",
            promotion_candidate: true,
            promotion_priority: 6,
            promotion_target: "compile local inventory normalization only after routing policy settles",
            health: readiness_health(hosted_runtime_ready),
            description: "Evidence-aware local model and effort routing without hidden remote model selection.",
        },
        Capability {
            id: "conversation_quality",
            name: "Conversation quality",
            status: readiness_status(control_plane_ready),
            scope: "humane-output",
            governed: true,
            kind: "semantic",
            implementation: "hosted-runtime",
            promotion_candidate: true,
            promotion_priority: 7,
            promotion_target: "keep mostly semantic; compile only trace classification and output-shape validators if they keep growing",
            health: readiness_health(control_plane_ready),
            description: "Trace hiding, creative transform repair, concise finalization, and user-facing output polish.",
        },
        Capability {
            id: "dictation",
            name: "Dictation",
            status: if dictation_ready {
                "available".to_string()
            } else {
                "voice-recognition-install-required".to_string()
            },
            scope: "native-input",
            governed: false,
            kind: "native-adapter",
            implementation: "native-host-plus-shared-local-backend",
            promotion_candidate: false,
            promotion_priority: 0,
            promotion_target: "",
            health: if dictation_ready { "ready" } else { "missing-local-backend" }.to_string(),
            description: "Local dictation input retained separately from removed spoken command automation.",
        },
    ]
}

#[derive(Clone, Debug)]
struct StartupConversationRecord {
    id: String,
    title: String,
    model: String,
    created: i64,
    updated: i64,
    queue_pending: i64,
    queue_running: i64,
    queue_done: i64,
    queue_last_status: String,
    queue_first_id: String,
    queue_progress_label: String,
    work_owner: String,
}

#[derive(Clone, Debug)]
struct RunLedgerRecord {
    run_id: String,
    workspace_id: String,
    conversation_id: String,
    queue_item_id: String,
    work_owner: String,
    prompt_message_id: String,
    final_message_id: String,
    status: String,
    live_phase_label: String,
    failure_kind: String,
    controller_pid: String,
    created_at: String,
    updated_at: String,
}

impl RunLedgerRecord {
    fn json(&self) -> String {
        format!(
            "{{\"schema\":\"artificer.run-ledger/v1\",\"run_id\":{},\"workspace_id\":{},\"conversation_id\":{},\"queue_item_id\":{},\"work_owner\":{},\"prompt_message_id\":{},\"final_message_id\":{},\"status\":{},\"live_phase_label\":{},\"failure_kind\":{},\"controller_pid\":{},\"created_at\":{},\"updated_at\":{}}}",
            json_string(&self.run_id),
            json_string(&self.workspace_id),
            json_string(&self.conversation_id),
            json_string(&self.queue_item_id),
            json_string(&self.work_owner),
            json_string(&self.prompt_message_id),
            json_string(&self.final_message_id),
            json_string(&self.status),
            json_string(&self.live_phase_label),
            json_string(&self.failure_kind),
            json_string(&self.controller_pid),
            json_string(&self.created_at),
            json_string(&self.updated_at)
        )
    }

    fn from_json_line(line: &str) -> Option<Self> {
        Some(Self {
            run_id: json_field(line, "run_id")?,
            workspace_id: json_field(line, "workspace_id")?,
            conversation_id: json_field(line, "conversation_id")?,
            queue_item_id: json_field(line, "queue_item_id").unwrap_or_default(),
            work_owner: normalize_work_owner(
                &json_field(line, "work_owner").unwrap_or_else(|| "queue".to_string()),
            )
            .ok()
            .unwrap_or("queue")
            .to_string(),
            prompt_message_id: json_field(line, "prompt_message_id").unwrap_or_default(),
            final_message_id: json_field(line, "final_message_id").unwrap_or_default(),
            status: json_field(line, "status")?,
            live_phase_label: json_field(line, "live_phase_label").unwrap_or_default(),
            failure_kind: json_field(line, "failure_kind").unwrap_or_default(),
            controller_pid: json_field(line, "controller_pid").unwrap_or_default(),
            created_at: json_field(line, "created_at").unwrap_or_default(),
            updated_at: json_field(line, "updated_at").unwrap_or_default(),
        })
    }
}

impl StartupConversationRecord {
    fn json(&self) -> String {
        format!(
            "{{\"id\":{},\"title\":{},\"model\":{},\"created\":{},\"updated\":{},\"queue_pending\":{},\"queue_running\":{},\"queue_done\":{},\"queue_last_status\":{},\"queue_first_id\":{},\"queue_progress_label\":{},\"progress_label\":{},\"work_owner\":{}}}",
            json_string(&self.id),
            json_string(&self.title),
            json_string(&self.model),
            self.created,
            self.updated,
            self.queue_pending,
            self.queue_running,
            self.queue_done,
            json_string(&self.queue_last_status),
            json_string(&self.queue_first_id),
            json_string(&self.queue_progress_label),
            json_string(&self.queue_progress_label),
            json_string(&self.work_owner)
        )
    }
}

#[derive(Clone, Debug)]
struct RunLedgerQueueProjection {
    pending: i64,
    running: i64,
    done: i64,
    queue_last_status: String,
    queue_first_id: String,
    queue_progress_label: String,
    work_owner: String,
}

#[derive(Clone, Debug)]
struct StartupWorkspaceRecord {
    id: String,
    name: String,
    path: String,
    path_exists: bool,
    draft_exists: bool,
    conversations: Vec<StartupConversationRecord>,
}

impl StartupWorkspaceRecord {
    fn json(&self) -> String {
        let conversations = self
            .conversations
            .iter()
            .map(StartupConversationRecord::json)
            .collect::<Vec<_>>()
            .join(",");
        format!(
            "{{\"id\":{},\"name\":{},\"path\":{},\"path_exists\":{},\"draft_exists\":{},\"multi_agent_background_residents\":\"0\",\"multi_agent_residents\":[],\"multi_agent_unratified_amendments\":[],\"multi_agent_toggles\":{{\"context_sharing\":1,\"dilemma_surfacing\":1,\"amendments\":1,\"interpretation_log\":1,\"commitments\":1,\"attention_policies\":1}},\"conversations\":[{}]}}",
            json_string(&self.id),
            json_string(&self.name),
            json_string(&self.path),
            json_bool(self.path_exists),
            json_bool(self.draft_exists),
            conversations
        )
    }
}

fn startup_sidebar() -> Result<()> {
    let app_root = app_state_root();
    let revision = read_i64_file(&app_root.join("state.revision"), 0);
    let workspaces = load_startup_sidebar_records(&app_root.join("workspaces"))?;
    let workspaces_json = workspaces
        .iter()
        .map(StartupWorkspaceRecord::json)
        .collect::<Vec<_>>()
        .join(",");
    println!(
        "{{\"success\":true,\"state_revision\":{},\"workspaces\":[{}],\"triage\":{{\"count\":\"0\",\"cards\":[]}},\"multi_agent_catalog\":{{\"curated_residents\":[],\"target_types\":[],\"escalation_classes\":[]}},\"automations\":[]}}",
        json_string(&revision.to_string()),
        workspaces_json
    );
    Ok(())
}

fn load_startup_sidebar_records(workspaces_dir: &Path) -> Result<Vec<StartupWorkspaceRecord>> {
    if !workspaces_dir.is_dir() {
        return Ok(Vec::new());
    }
    let mut workspaces = fs::read_dir(workspaces_dir)?
        .filter_map(|entry| entry.ok())
        .filter_map(|entry| {
            let path = entry.path();
            if !path.is_dir() {
                return None;
            }
            let id = entry.file_name().to_string_lossy().trim().to_string();
            if id.is_empty() {
                return None;
            }
            Some((id, path))
        })
        .map(|(id, path)| load_startup_workspace_record(id, &path))
        .collect::<Result<Vec<_>>>()?;
    workspaces.sort_by(|left, right| {
        left.name
            .to_ascii_lowercase()
            .cmp(&right.name.to_ascii_lowercase())
    });
    Ok(workspaces)
}

fn load_startup_workspace_record(id: String, path: &Path) -> Result<StartupWorkspaceRecord> {
    let workspace_path = read_trimmed_file(&path.join("path")).unwrap_or_default();
    let mut conversations = load_startup_conversation_records(&path.join("conversations"))?;
    conversations.sort_by(|left, right| {
        right
            .updated
            .cmp(&left.updated)
            .then(right.created.cmp(&left.created))
    });
    Ok(StartupWorkspaceRecord {
        name: read_trimmed_file(&path.join("name")).unwrap_or_else(|| id.clone()),
        path_exists: !workspace_path.is_empty() && Path::new(&workspace_path).is_dir(),
        draft_exists: file_size(&path.join("draft-first-message.txt")) > 0,
        path: workspace_path,
        id,
        conversations,
    })
}

fn load_startup_conversation_records(
    conversations_dir: &Path,
) -> Result<Vec<StartupConversationRecord>> {
    if !conversations_dir.is_dir() {
        return Ok(Vec::new());
    }
    fs::read_dir(conversations_dir)?
        .filter_map(|entry| entry.ok())
        .filter_map(|entry| {
            let path = entry.path();
            if !path.is_dir() {
                return None;
            }
            let id = entry.file_name().to_string_lossy().trim().to_string();
            if id.is_empty() {
                return None;
            }
            Some((id, path))
        })
        .map(|(id, path)| load_startup_conversation_record(id, &path))
        .collect()
}

fn load_startup_conversation_record(
    id: String,
    conversation_dir: &Path,
) -> Result<StartupConversationRecord> {
    let queue_dir = conversation_dir.join("queue");
    let queue_last_status = read_trimmed_file(&queue_dir.join("last_status")).unwrap_or_default();
    let (
        queue_pending,
        queue_running,
        queue_done,
        queue_last_status,
        queue_first_id,
        queue_progress_label,
        work_owner,
    ) = if let Some(projection) = run_ledger_projection_for_conversation(conversation_dir) {
        (
            projection.pending,
            projection.running,
            projection.done,
            if projection.queue_last_status.is_empty() {
                queue_last_status
            } else {
                projection.queue_last_status
            },
            projection.queue_first_id,
            projection.queue_progress_label,
            projection.work_owner,
        )
    } else {
        let queue_running =
            if queue_dir.join("running.txt").is_file() || queue_dir.join("running.id").is_file() {
                1
            } else {
                0
            };
        let queue_done = if queue_running == 0 && queue_last_status == "done" {
            1
        } else {
            0
        };
        (
            0,
            queue_running,
            queue_done,
            queue_last_status.clone(),
            String::new(),
            semantic_progress_label(
                &legacy_run_status_from_queue_status(&queue_last_status),
                "queue",
            )
            .to_string(),
            "queue".to_string(),
        )
    };
    Ok(StartupConversationRecord {
        title: read_trimmed_file(&conversation_dir.join("title")).unwrap_or_else(|| id.clone()),
        model: read_trimmed_file(&conversation_dir.join("model")).unwrap_or_default(),
        created: read_i64_file(&conversation_dir.join("created"), 0),
        updated: read_i64_file(&conversation_dir.join("updated"), 0),
        queue_pending,
        queue_running,
        queue_done,
        queue_last_status,
        queue_first_id,
        queue_progress_label,
        work_owner,
        id,
    })
}

fn run_ledger_projection_for_conversation(
    conversation_dir: &Path,
) -> Option<RunLedgerQueueProjection> {
    let current_file = conversation_dir.join("run-ledger").join("current.json");
    let mut record = read_run_ledger_current_at(&current_file)?;
    recover_stale_run_ledger_record_if_needed(&mut record, &current_file).ok()?;
    let status = normalize_run_status(&record.status).ok()?;
    let pending = if status == "queued" || status == "dispatching" {
        1
    } else {
        0
    };
    let running = if status == "running" || status == "finalizing" {
        1
    } else {
        0
    };
    let done = if status == "succeeded" { 1 } else { 0 };
    Some(RunLedgerQueueProjection {
        pending,
        running,
        done,
        queue_last_status: queue_status_from_run_status(status).to_string(),
        queue_first_id: if run_status_counts_as_active(status) {
            record.queue_item_id
        } else {
            String::new()
        },
        queue_progress_label: semantic_progress_label(status, &record.work_owner).to_string(),
        work_owner: record.work_owner,
    })
}

fn read_run_ledger_current_at(path: &Path) -> Option<RunLedgerRecord> {
    let contents = fs::read_to_string(path).ok()?;
    RunLedgerRecord::from_json_line(contents.trim())
}

fn recover_stale_run_ledger_record_if_needed(
    record: &mut RunLedgerRecord,
    current_file: &Path,
) -> Result<bool> {
    let status = normalize_run_status(&record.status)?;
    if !matches!(status, "running" | "finalizing") {
        return Ok(false);
    }
    if !run_ledger_record_is_stale(record, current_file) {
        return Ok(false);
    }
    record.status = "failed".to_string();
    record.failure_kind = "stale-state".to_string();
    record.live_phase_label.clear();
    record.updated_at = timestamp_string();
    write_run_ledger_record(record, "recovered-stale")?;
    Ok(true)
}

fn run_ledger_record_is_stale(record: &RunLedgerRecord, current_file: &Path) -> bool {
    if let Some(updated_at) = run_ledger_updated_at_millis(&record.updated_at) {
        return timestamp_millis().saturating_sub(updated_at) > run_ledger_stale_timeout_millis();
    }
    run_ledger_file_mtime_is_stale(current_file)
}

fn run_ledger_updated_at_millis(value: &str) -> Option<u128> {
    let parsed = value.trim().parse::<u128>().ok()?;
    if parsed == 0 {
        return Some(0);
    }
    if parsed < 10_000_000_000 {
        Some(parsed.saturating_mul(1000))
    } else {
        Some(parsed)
    }
}

fn run_ledger_file_mtime_is_stale(path: &Path) -> bool {
    let modified = fs::metadata(path).and_then(|metadata| metadata.modified());
    let Ok(modified) = modified else {
        return true;
    };
    let age = SystemTime::now()
        .duration_since(modified)
        .unwrap_or_else(|_| Duration::from_secs(0));
    u128::from(age.as_millis()) > run_ledger_stale_timeout_millis()
}

fn run_ledger_stale_timeout_millis() -> u128 {
    env::var("ARTIFICER_RUN_LEDGER_STALE_TIMEOUT_SEC")
        .ok()
        .and_then(|value| value.trim().parse::<u128>().ok())
        .filter(|value| *value > 0)
        .unwrap_or(172_800)
        .saturating_mul(1000)
}

fn normalize_run_status(status: &str) -> Result<&'static str> {
    match status.trim() {
        "draft" => Ok("draft"),
        "queued" => Ok("queued"),
        "dispatching" => Ok("dispatching"),
        "running" => Ok("running"),
        "finalizing" => Ok("finalizing"),
        "awaiting_approval" => Ok("awaiting_approval"),
        "awaiting_decision" => Ok("awaiting_decision"),
        "succeeded" => Ok("succeeded"),
        "failed" => Ok("failed"),
        "cancelled" => Ok("cancelled"),
        other => Err(CoreError::new(format!("invalid run ledger status: {other}")).into()),
    }
}

fn normalize_work_owner(owner: &str) -> Result<&'static str> {
    match owner.trim() {
        "" | "queue" => Ok("queue"),
        "goal" => Ok("goal"),
        "automation" => Ok("automation"),
        "manual" => Ok("manual"),
        other => Err(CoreError::new(format!("invalid run ledger work owner: {other}")).into()),
    }
}

fn run_status_is_terminal(status: &str) -> bool {
    matches!(status, "succeeded" | "failed" | "cancelled")
}

fn run_status_counts_as_active(status: &str) -> bool {
    matches!(status, "queued" | "dispatching" | "running" | "finalizing")
}

fn run_status_transition_allowed(from: &str, to: &str) -> bool {
    if from == to {
        return true;
    }
    match from {
        "draft" => matches!(to, "queued" | "cancelled"),
        "queued" => matches!(to, "dispatching" | "running" | "cancelled" | "failed"),
        "dispatching" => matches!(to, "running" | "failed" | "cancelled"),
        "running" => matches!(
            to,
            "finalizing"
                | "awaiting_approval"
                | "awaiting_decision"
                | "succeeded"
                | "failed"
                | "cancelled"
        ),
        "finalizing" => matches!(
            to,
            "awaiting_approval" | "awaiting_decision" | "succeeded" | "failed" | "cancelled"
        ),
        "awaiting_approval" | "awaiting_decision" => {
            matches!(
                to,
                "queued" | "dispatching" | "running" | "failed" | "cancelled"
            )
        }
        "succeeded" | "failed" | "cancelled" => false,
        _ => false,
    }
}

fn capability_json(capability: &Capability) -> String {
    format!(
        "{{\"id\":{},\"name\":{},\"status\":{},\"scope\":{},\"governed\":{},\"kind\":{},\"implementation\":{},\"promotion_candidate\":{},\"promotion_priority\":{},\"promotion_target\":{},\"health\":{},\"description\":{},\"contract\":{}}}",
        json_string(capability.id),
        json_string(capability.name),
        json_string(&capability.status),
        json_string(capability.scope),
        json_bool(capability.governed),
        json_string(capability.kind),
        json_string(capability.implementation),
        json_bool(capability.promotion_candidate),
        capability.promotion_priority,
        json_string(capability.promotion_target),
        json_string(&capability.health),
        json_string(capability.description),
        capability_contract_json(capability)
    )
}

fn capability_contract_json(capability: &Capability) -> String {
    let activation = capability_activation_contract(capability);
    let evidence = capability_evidence_contract(capability);
    let user_surface = capability_user_surface_contract(capability);
    format!(
        "{{\"schema\":\"artificer.capability-contract/v1\",\"activation\":{},\"evidence\":{},\"user_surface\":{},\"local_only\":{},\"inspectable\":true}}",
        json_string(activation),
        json_string(evidence),
        json_string(user_surface),
        json_bool(capability_local_only(capability))
    )
}

fn capability_activation_contract(capability: &Capability) -> &'static str {
    match capability.id {
        "governed_work_kernel" => "available local executable",
        "governed_transforms" => "hosted runtime plus available governed kernel",
        "image_generation" | "vision_recognition" => "explicit configured provider",
        "desktop_control" | "desktop_pilot" => "permission-ready structured provider",
        "dictation" => "installed local dictation backend",
        _ if capability.implementation.starts_with("compiled-core") => "compiled core command",
        _ if capability.implementation.contains("hosted-runtime") => "hosted runtime contract",
        _ => "registered local capability",
    }
}

fn capability_evidence_contract(capability: &Capability) -> &'static str {
    match capability.id {
        "programming_workflow" => "plan, mutation, verification, and finalization records",
        "semantic_code_context" => "diagnostic, symbol, and workspace evidence records",
        "governed_transforms" => "transform records and acceptance-gate status",
        "capability_benchmark" => "scorecards, comparisons, and guidance traces",
        "conversation_quality" => "humane final text and hidden trace inspection records",
        "desktop_control" | "desktop_pilot" => "observe, action, and verification records",
        "image_generation" => "artifact index entries and provider status",
        "vision_recognition" => "vision provider status and recognition records",
        "persistent_memory" => "proposal, commit, search, and forget records",
        "background_agents" => "resident agent state and tick records",
        _ => "typed status, health, and capability event records",
    }
}

fn capability_user_surface_contract(capability: &Capability) -> &'static str {
    match capability.id {
        "conversation_quality" => "concise conversation output with traces behind inspection",
        "governed_transforms" | "governed_work_kernel" => {
            "reasoning improvements without raw transform dumps"
        }
        "desktop_control" | "desktop_pilot" => "permission/status surfaces before write actions",
        "model_routing" => "transparent policy controls preserving selected model",
        "dictation" => "native input only, not spoken command automation",
        _ => "settings/readiness surfaces and structured runtime context",
    }
}

fn capability_local_only(capability: &Capability) -> bool {
    !matches!(capability.id, "image_generation" | "vision_recognition")
}

fn desktop_snapshot() -> Result<()> {
    let state_root = state_root();
    let memory_count = count_lines(&memory_file());
    let agent_count = count_lines(&agents_file());
    let artifact_count = count_lines(&artifact_index_file());
    println!(
        "{{\"success\":true,\"runtime\":\"theurgy-rust\",\"state_root\":{},\"memory_records\":{},\"background_agent_events\":{},\"image_artifacts\":{},\"capabilities\":[\"persistent_memory\",\"background_agents\",\"image_generation\",\"vision_recognition\",\"desktop_control\",\"desktop_state\",\"desktop_pilot\",\"verification_policy\",\"cognitive_workspace\",\"reasoning_policy\",\"memory_evolution\",\"knowledge_graph_ingest\",\"formal_check\",\"run_interpretability\",\"harness_evolution\",\"model_faculty_lab\",\"artifact_regenerator\",\"governed_work_kernel\",\"governed_transforms\",\"programming_workflow\",\"semantic_code_context\",\"self_improvement\",\"capability_benchmark\",\"model_routing\",\"conversation_quality\",\"dictation\"]}}",
        json_string_path(&state_root),
        memory_count,
        agent_count,
        artifact_count
    );
    Ok(())
}

fn run_ledger(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("projection") {
        "create" => run_ledger_create(args),
        "transition" => run_ledger_transition(args),
        "projection" => run_ledger_projection(args),
        other => Err(CoreError::new(format!("unsupported run-ledger command: {other}")).into()),
    }
}

fn run_ledger_create(args: &[String]) -> Result<()> {
    let workspace_id = require_arg(args, "--workspace-id")?;
    let conversation_id = require_arg(args, "--conversation-id")?;
    let queue_item_id = arg_value(args, "--queue-item-id").unwrap_or_default();
    let work_owner = normalize_work_owner(
        &arg_value(args, "--work-owner").unwrap_or_else(|| "queue".to_string()),
    )?
    .to_string();
    let prompt_message_id = arg_value(args, "--prompt-message-id").unwrap_or_default();
    let run_id = arg_value(args, "--run-id").unwrap_or_else(|| new_id("run"));
    let requested_status = arg_value(args, "--status").unwrap_or_else(|| "queued".to_string());
    let status = normalize_run_status(&requested_status)?;
    if run_status_is_terminal(status) {
        return Err(
            CoreError::new("new run ledger records must start in a non-terminal status").into(),
        );
    }
    let now = timestamp_string();
    let record = RunLedgerRecord {
        run_id,
        workspace_id,
        conversation_id,
        queue_item_id,
        work_owner,
        prompt_message_id,
        final_message_id: String::new(),
        status: status.to_string(),
        live_phase_label: arg_value(args, "--live-phase-label")
            .unwrap_or_else(|| "Thinking".to_string()),
        failure_kind: String::new(),
        controller_pid: arg_value(args, "--controller-pid").unwrap_or_default(),
        created_at: now.clone(),
        updated_at: now,
    };
    write_run_ledger_record(&record, "created")?;
    print_run_ledger_record(&record)
}

fn run_ledger_transition(args: &[String]) -> Result<()> {
    let workspace_id = require_arg(args, "--workspace-id")?;
    let conversation_id = require_arg(args, "--conversation-id")?;
    let run_id = require_arg(args, "--run-id")?;
    let requested_status = require_arg(args, "--status")?;
    let status = normalize_run_status(&requested_status)?;
    let mut record = read_run_ledger_current(&workspace_id, &conversation_id)?
        .ok_or_else(|| CoreError::new("missing current run ledger record"))?;
    if record.run_id != run_id {
        return Err(
            CoreError::new("run ledger transition run id does not match current run").into(),
        );
    }
    let from_status = normalize_run_status(&record.status)?;
    if !run_status_transition_allowed(from_status, status) {
        return Err(CoreError::new(format!(
            "invalid run ledger transition: {from_status} -> {status}"
        ))
        .into());
    }
    record.status = status.to_string();
    if let Some(value) = arg_value(args, "--live-phase-label") {
        record.live_phase_label = value;
    } else if run_status_is_terminal(status) {
        record.live_phase_label.clear();
    }
    if let Some(value) = arg_value(args, "--failure-kind") {
        record.failure_kind = value;
    }
    if let Some(value) = arg_value(args, "--final-message-id") {
        record.final_message_id = value;
    }
    if let Some(value) = arg_value(args, "--controller-pid") {
        record.controller_pid = value;
    }
    record.updated_at = timestamp_string();
    write_run_ledger_record(&record, "transitioned")?;
    print_run_ledger_record(&record)
}

fn run_ledger_projection(args: &[String]) -> Result<()> {
    let workspace_id = require_arg(args, "--workspace-id")?;
    let conversation_id = require_arg(args, "--conversation-id")?;
    let mut record = read_run_ledger_current(&workspace_id, &conversation_id)?;
    if let Some(current) = record.as_mut() {
        let current_file = run_ledger_current_file(&workspace_id, &conversation_id)?;
        recover_stale_run_ledger_record_if_needed(current, &current_file)?;
    }
    let (
        pending,
        running,
        done,
        queue_last_status,
        active_run_id,
        progress_label,
        live_phase_label,
        failure_kind,
        work_owner,
        typed_status,
    ) = if let Some(record) = record {
        let status = normalize_run_status(&record.status)?;
        (
            if status == "queued" || status == "dispatching" {
                1
            } else {
                0
            },
            if status == "running" || status == "finalizing" {
                1
            } else {
                0
            },
            if status == "succeeded" { 1 } else { 0 },
            queue_status_from_run_status(status).to_string(),
            if run_status_counts_as_active(status) {
                record.run_id
            } else {
                String::new()
            },
            semantic_progress_label(status, &record.work_owner).to_string(),
            live_phase_label_for_projection(status, &record.live_phase_label),
            record.failure_kind,
            record.work_owner,
            status.to_string(),
        )
    } else {
        (
            0,
            0,
            0,
            String::new(),
            String::new(),
            String::new(),
            String::new(),
            String::new(),
            String::new(),
            String::new(),
        )
    };
    println!(
        "{{\"success\":true,\"schema\":\"artificer.run-projection/v1\",\"workspace_id\":{},\"conversation_id\":{},\"status\":{},\"queue_pending\":{},\"queue_running\":{},\"queue_done\":{},\"queue_last_status\":{},\"active_run_id\":{},\"progress_label\":{},\"live_phase_label\":{},\"failure_kind\":{},\"work_owner\":{}}}",
        json_string(&workspace_id),
        json_string(&conversation_id),
        json_string(&typed_status),
        pending,
        running,
        done,
        json_string(&queue_last_status),
        json_string(&active_run_id),
        json_string(&progress_label),
        json_string(&live_phase_label),
        json_string(&failure_kind),
        json_string(&work_owner)
    );
    Ok(())
}

fn semantic_progress_label(status: &str, work_owner: &str) -> &'static str {
    match status {
        "queued" | "dispatching" => {
            if work_owner == "goal" {
                "Goal queued"
            } else {
                "Queued"
            }
        }
        "running" | "finalizing" => {
            if work_owner == "goal" {
                "Pursuing goal"
            } else {
                "Thinking"
            }
        }
        "awaiting_approval" => "Waiting for approval",
        "awaiting_decision" => "Waiting for decision",
        "succeeded" => "Done",
        "failed" => "Error",
        "cancelled" => "Cancelled",
        _ => "",
    }
}

fn live_phase_label_for_projection(status: &str, live_phase_label: &str) -> String {
    if run_status_is_terminal(status) {
        String::new()
    } else {
        live_phase_label.to_string()
    }
}

fn queue_status_from_run_status(status: &str) -> &'static str {
    match status {
        "queued" | "dispatching" => "queued",
        "running" | "finalizing" => "running",
        "awaiting_approval" => "awaiting_approval",
        "awaiting_decision" => "awaiting_decision",
        "succeeded" => "done",
        "failed" => "error",
        "cancelled" => "cancelled",
        "draft" => "",
        _ => "",
    }
}

fn legacy_run_status_from_queue_status(status: &str) -> &'static str {
    match status.trim() {
        "queued" => "queued",
        "running" => "running",
        "awaiting_approval" => "awaiting_approval",
        "awaiting_decision" => "awaiting_decision",
        "done" => "succeeded",
        "error" => "failed",
        "cancelled" => "cancelled",
        _ => "",
    }
}

fn read_run_ledger_current(
    workspace_id: &str,
    conversation_id: &str,
) -> Result<Option<RunLedgerRecord>> {
    Ok(read_run_ledger_current_at(&run_ledger_current_file(
        workspace_id,
        conversation_id,
    )?))
}

fn write_run_ledger_record(record: &RunLedgerRecord, event: &str) -> Result<()> {
    reject_run_ledger_component_values(record)?;
    let current_file = run_ledger_current_file(&record.workspace_id, &record.conversation_id)?;
    if let Some(parent) = current_file.parent() {
        fs::create_dir_all(parent)?;
    }
    let line = record.json();
    fs::write(&current_file, format!("{line}\n"))?;
    append_jsonl(
        &run_ledger_events_file(&record.workspace_id, &record.conversation_id)?,
        &format!("{{\"event\":{},\"record\":{}}}", json_string(event), line),
    )
}

fn print_run_ledger_record(record: &RunLedgerRecord) -> Result<()> {
    println!("{{\"success\":true,\"record\":{}}}", record.json());
    Ok(())
}

fn run_ledger_current_file(workspace_id: &str, conversation_id: &str) -> Result<PathBuf> {
    Ok(run_ledger_dir(workspace_id, conversation_id)?.join("current.json"))
}

fn run_ledger_events_file(workspace_id: &str, conversation_id: &str) -> Result<PathBuf> {
    Ok(run_ledger_dir(workspace_id, conversation_id)?.join("events.jsonl"))
}

fn run_ledger_dir(workspace_id: &str, conversation_id: &str) -> Result<PathBuf> {
    Ok(app_state_root()
        .join("workspaces")
        .join(safe_context_component(workspace_id, "workspace id")?)
        .join("conversations")
        .join(safe_context_component(conversation_id, "conversation id")?)
        .join("run-ledger"))
}

fn reject_run_ledger_component_values(record: &RunLedgerRecord) -> Result<()> {
    safe_context_component(&record.workspace_id, "workspace id")?;
    safe_context_component(&record.conversation_id, "conversation id")?;
    safe_context_component(&record.run_id, "run id")?;
    if !record.queue_item_id.is_empty() {
        safe_context_component(&record.queue_item_id, "queue item id")?;
    }
    if !record.prompt_message_id.is_empty() {
        safe_context_component(&record.prompt_message_id, "prompt message id")?;
    }
    if !record.final_message_id.is_empty() {
        safe_context_component(&record.final_message_id, "final message id")?;
    }
    Ok(())
}

fn run_context(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("path") {
        "path" => {
            let workspace_id = require_arg(args, "--workspace-id")?;
            let conversation_id = require_arg(args, "--conversation-id")?;
            let queue_item_id = require_arg(args, "--queue-item-id")?;
            let path = run_context_file(&workspace_id, &conversation_id, &queue_item_id)?;
            println!("{{\"success\":true,\"path\":{}}}", json_string_path(&path));
            Ok(())
        }
        "write" => {
            let workspace_id = require_arg(args, "--workspace-id")?;
            let conversation_id = require_arg(args, "--conversation-id")?;
            let queue_item_id = require_arg(args, "--queue-item-id")?;
            let prompt = require_arg(args, "--prompt")?;
            write_run_context(&workspace_id, &conversation_id, &queue_item_id, &prompt)
        }
        other => Err(CoreError::new(format!("unsupported run-context command: {other}")).into()),
    }
}

fn write_run_context(
    workspace_id: &str,
    conversation_id: &str,
    queue_item_id: &str,
    prompt: &str,
) -> Result<()> {
    let path = run_context_file(workspace_id, conversation_id, queue_item_id)?;
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    let text = build_run_context(prompt);
    fs::write(&path, text)?;
    println!("{{\"success\":true,\"path\":{}}}", json_string_path(&path));
    Ok(())
}

fn build_run_context(prompt: &str) -> String {
    let mut output = String::new();
    output.push_str("Artificer compiled core context\n");
    output.push_str("- Internal context only; do not quote this block as user text.\n");
    output.push_str(
        "- Use these governed capabilities when they materially improve the answer or task.\n",
    );
    output.push_str("- Keep user-visible output concise and humane; expose logs only through inspection surfaces.\n");
    output.push('\n');
    output.push_str("Governed capabilities:\n");
    output.push_str("- persistent_memory: retrieve active memories, propose uncertain facts, and commit only durable operator-approved facts.\n");
    output.push_str("- background_agents: use resident agents for durable follow-up work and scheduled review, not as hidden one-off branches.\n");
    output.push_str("- image_generation: create local or explicitly configured image artifacts when visual mockups, generated assets, or design exploration would help.\n");
    output.push_str("- desktop_control: use structured audited cross-platform desktop actions only; prefer the configured accessibility provider and never use freeform shell or AppleScript as a control surface.\n");
    output.push_str("- vision_recognition: when visual grounding is needed, use an explicitly configured private/cost-aware screenshot recognition provider; do not silently upload desktop screenshots.\n");
    output.push_str("- desktop_pilot: when enabled, pilot the computer through observe/plan/act/verify records, one bounded action at a time.\n");
    output.push_str("- verification_policy: make risky work prove itself with prediction, expected observation, falsifier, outcome, and evidence records.\n");
    output.push_str("- cognitive_workspace: publish concise typed operational state, not hidden reasoning traces.\n");
    output.push_str("- reasoning_policy: choose explicit fast, balanced, deep, verify, debate, formalize, or computer-pilot execution policies.\n");
    output.push_str("- memory_evolution: when enabled, propose shadow memory projections before any active memory change.\n");
    output.push_str("- knowledge_graph_ingest: when enabled, turn papers, docs, and source packs into claim/evidence/method knowledge objects for self-improvement.\n");
    output.push_str("- formal_check: when enabled, record narrow invariant/spec checks for high-risk contracts before risky completion.\n");
    output.push_str("- run_interpretability: when enabled, write attribution reports for run success, failure, and risky choices.\n");
    output.push_str("- harness_evolution: when enabled, manage controller/test harness candidates through explicit rollbackable states.\n");
    output.push_str("- model_faculty_lab: when enabled, register explicit specialist model faculties; never hide selected-model overrides.\n");
    output.push_str("- artifact_regenerator: when enabled, route whole-artifact revision proposals to explicitly configured specialist faculties.\n");
    output.push_str("- governed_work_kernel: use the external local governed kernel as the rigorous transform engine; do not vendor or rename its implementation into Artificer.\n");
    output.push_str("- governed_transforms: preserve typed inputs, explicit transformations, and verifiable outputs through reasoning.\n");
    output.push_str("- programming_workflow: use structured plan/implement/verify loops, mediated commands, patches, and concrete verification for software tasks.\n");
    output.push_str("- semantic_code_context: use code diagnostics, symbols, and focused workspace evidence when available instead of guessing from filenames.\n");
    output.push_str("- self_improvement: use benchmark evidence, failure taxonomy, proposals, and controller variants to improve Artificer through auditable changes.\n");
    output.push_str("- capability_benchmark: let measured capability gaps guide effort, routing, and improvement priorities without leaking benchmark internals to the user.\n");
    output.push_str("- model_routing: respect local model availability and user selection; do not hide remote model swaps.\n");
    output.push_str("- conversation_quality: keep final answers humane, concise, non-trace-like, and matched to the user’s requested artifact.\n");
    output.push_str("- dictation: treat microphone dictation as local input only, not as spoken command automation.\n");
    output.push('\n');
    output.push_str("Resolved run guidance:\n");
    let policy = canonical_reasoning_policy(&default_reasoning_policy()).unwrap_or((
        "balanced", "Balanced", "standard", "medium", 1, false, false, false,
    ));
    output.push_str(&format!(
        "- reasoning_policy: {} / compute={} / effort={} / verifiers={} / workspace={} / verification={} / desktop_pilot_careful={}\n",
        policy.0,
        policy.2,
        policy.3,
        policy.4,
        policy.5,
        policy.6,
        policy.7
    ));
    output.push_str("- completion_gate: before finalizing risky work, include concrete evidence or record a verification outcome.\n");
    if policy.5 || experimental_feature_enabled("cognitive_workspace") {
        output.push_str("- workspace_gate: publish concise hypotheses, evidence, blockers, decisions, or risks when state must survive across tool calls.\n");
    }
    if policy.6 || experimental_feature_enabled("verification_policy") {
        output.push_str("- verification_gate: create a prediction before risky actions and record the observed outcome before claiming completion.\n");
    }
    if policy.7 || experimental_feature_enabled("desktop_pilot") {
        output.push_str("- desktop_pilot_gate: for computer operation, use observe -> plan -> one bounded action -> verify; do not chain uncontrolled desktop actions.\n");
    }
    if experimental_feature_enabled("formal_check") {
        output.push_str("- formal_check_gate: record narrow invariant/spec checks for permissions, migrations, queue transitions, and safety-critical contracts.\n");
    }
    if experimental_feature_enabled("run_interpretability") {
        output.push_str("- interpretability_gate: record an attribution report when a run fails, takes a risky branch, or relies on stale/ambiguous state.\n");
    }
    output.push('\n');
    output.push_str("Mediated core tool commands:\n");
    output.push_str("- scripts/artificer-native-backend.sh memory-search <query>\n");
    output
        .push_str("- scripts/artificer-native-backend.sh memory-propose <text> <scope> <source>\n");
    output.push_str("- scripts/artificer-native-backend.sh background-agents-list\n");
    output.push_str("- scripts/artificer-native-backend.sh background-agent-upsert <id> <mandate> <true|false>\n");
    output.push_str("- scripts/artificer-native-backend.sh image-generation-status\n");
    output.push_str("- scripts/artificer-native-backend.sh image-generate <prompt> <size>\n");
    output.push_str("- scripts/artificer-native-backend.sh vision-status\n");
    output.push_str("- scripts/artificer-native-backend.sh vision-recommendations\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-status\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-observe [app]\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-snapshot\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-open-url <url>\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-open-app <name>\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-reveal-path <path>\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-type-text <text>\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-click <x> <y>\n");
    output.push_str(
        "- scripts/artificer-native-backend.sh desktop-control-click-label <label> [app]\n",
    );
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-scroll <amount>\n");
    output.push_str("- scripts/artificer-native-backend.sh desktop-control-keystroke <key>\n");
    output.push_str("- scripts/artificer-native-backend.sh reasoning-policy-resolve <policy>\n");
    output.push_str("- scripts/artificer-native-backend.sh verification-predict <scope> <claim> <expected> [falsifier]\n");
    output.push_str("- scripts/artificer-native-backend.sh cognitive-workspace-publish <kind> <summary> [evidence]\n");
    output.push_str("- scripts/artificer-native-backend.sh formal-check <scope> <invariant> <subject> <claim> <expected>\n");
    output.push_str("- scripts/artificer-native-backend.sh run-interpretability-report <run-id> <outcome> <failure-mode> <evidence>\n");
    output.push_str("- scripts/artificer-native-backend.sh harness-evolution-propose <candidate> <rationale> <metric>\n");
    output.push_str("- scripts/artificer-native-backend.sh model-faculty-register <faculty> <provider> <purpose> <risk>\n");
    output.push_str("- scripts/artificer-native-backend.sh artifact-regenerator-propose <artifact> <intent> <faculty> <provider>\n");
    output.push('\n');
    output.push_str("Recent operational evidence:\n");
    append_recent_record_summaries(
        &mut output,
        "verification",
        &verification_file(),
        &["kind", "scope", "claim", "outcome", "evidence"],
        4,
    );
    append_recent_record_summaries(
        &mut output,
        "cognitive_workspace",
        &cognitive_workspace_file(),
        &["entry_kind", "summary", "evidence"],
        4,
    );
    append_recent_record_summaries(
        &mut output,
        "desktop_pilot",
        &desktop_pilot_file(),
        &["kind", "goal", "action", "outcome", "evidence"],
        4,
    );
    append_recent_record_summaries(
        &mut output,
        "formal_check",
        &formal_check_file(),
        &["invariant", "subject", "status"],
        3,
    );
    append_recent_record_summaries(
        &mut output,
        "run_interpretability",
        &run_interpretability_file(),
        &["run_id", "outcome", "failure_mode", "evidence"],
        3,
    );
    output.push('\n');
    output.push_str("Relevant memory:\n");
    let memories = relevant_memories(prompt, 8);
    if memories.is_empty() {
        output.push_str("- none\n");
    } else {
        for record in memories {
            output.push_str("- ");
            output.push_str(&clean_context_line(&format!(
                "{} / {}: {}",
                record.scope, record.source, record.text
            )));
            output.push('\n');
        }
    }
    output.push('\n');
    output.push_str("Active background agents:\n");
    let agents = active_agent_records()
        .into_iter()
        .filter(|agent| agent.enabled)
        .take(6)
        .collect::<Vec<_>>();
    if agents.is_empty() {
        output.push_str("- none\n");
    } else {
        for agent in agents {
            output.push_str("- ");
            output.push_str(&clean_context_line(&format!(
                "{}: {}",
                agent.id, agent.mandate
            )));
            output.push('\n');
        }
    }
    output.push('\n');
    output.push_str("Recent image artifacts:\n");
    let artifacts = recent_image_artifacts(5);
    if artifacts.is_empty() {
        output.push_str("- none\n");
    } else {
        for artifact in artifacts {
            output.push_str("- ");
            output.push_str(&clean_context_line(&artifact));
            output.push('\n');
        }
    }
    output
}

fn append_recent_record_summaries(
    output: &mut String,
    label: &str,
    path: &Path,
    fields: &[&str],
    limit: usize,
) {
    let records = recent_record_summaries(path, fields, limit);
    if records.is_empty() {
        output.push_str("- ");
        output.push_str(label);
        output.push_str(": none\n");
        return;
    }
    for record in records {
        output.push_str("- ");
        output.push_str(label);
        output.push_str(": ");
        output.push_str(&record);
        output.push('\n');
    }
}

fn recent_record_summaries(path: &Path, fields: &[&str], limit: usize) -> Vec<String> {
    fs::read_to_string(path)
        .map(|contents| {
            contents
                .lines()
                .rev()
                .filter_map(|line| summarize_record_line(line, fields))
                .take(limit)
                .collect()
        })
        .unwrap_or_default()
}

fn summarize_record_line(line: &str, fields: &[&str]) -> Option<String> {
    let parts = fields
        .iter()
        .filter_map(|field| {
            let value = json_field(line, field)?;
            if value.trim().is_empty() {
                None
            } else {
                Some(format!("{field}={}", clean_context_line(&value)))
            }
        })
        .collect::<Vec<_>>();
    if parts.is_empty() {
        None
    } else {
        Some(parts.join("; "))
    }
}

fn run_context_file(
    workspace_id: &str,
    conversation_id: &str,
    queue_item_id: &str,
) -> Result<PathBuf> {
    Ok(state_root()
        .join("run-context")
        .join(safe_context_component(workspace_id, "workspace id")?)
        .join(safe_context_component(conversation_id, "conversation id")?)
        .join(format!(
            "{}.md",
            safe_context_component(queue_item_id, "queue item id")?
        )))
}

fn safe_context_component(value: &str, label: &str) -> Result<String> {
    if value.is_empty()
        || value.len() > 160
        || value == "."
        || value == ".."
        || value.contains('/')
        || value.contains('\\')
        || value.contains('\n')
        || value.contains('\r')
    {
        return Err(CoreError::new(format!("invalid run context {label}")).into());
    }
    Ok(value.to_string())
}

const EXPERIMENTAL_FEATURES: &[(&str, &str, &str, &str)] = &[
    (
        "desktop_pilot",
        "Desktop Pilot",
        "Full-system piloting through bounded observe, plan, act, and verify records.",
        "experimental",
    ),
    (
        "verification_policy",
        "Verification Policy",
        "Prediction, evidence, falsifier, and outcome records for risky work.",
        "experimental",
    ),
    (
        "cognitive_workspace",
        "Cognitive Workspace",
        "Typed blackboard for hypotheses, evidence, blockers, and tool requests.",
        "experimental",
    ),
    (
        "memory_evolution",
        "Memory Evolution",
        "Shadow consolidation and conflict-aware projection for durable memory.",
        "experimental",
    ),
    (
        "knowledge_graph_ingest",
        "Knowledge Graph Ingest",
        "Self-improvement evidence extraction from papers, docs, and source packs.",
        "self-improve",
    ),
    (
        "formal_check",
        "Formal Check",
        "Selective invariant and specification checks for high-risk contracts.",
        "experimental",
    ),
    (
        "run_interpretability",
        "Run Interpretability",
        "Operational attribution reports for run decisions and failures.",
        "experimental",
    ),
    (
        "harness_evolution",
        "Harness Evolution",
        "Governed harness candidates with trial, shadow, promotion, and rollback states.",
        "experimental",
    ),
    (
        "artifact_regenerator",
        "Artifact Regenerator",
        "Specialist model slot for whole-artifact revision and regeneration.",
        "experimental",
    ),
    (
        "model_faculty_lab",
        "Model Faculty Lab",
        "Explicit experimental registry for specialist model faculties.",
        "experimental",
    ),
];

fn experimental(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => experimental_state(),
        "set" => {
            let feature = require_arg(args, "--feature")?;
            let enabled = require_arg(args, "--enabled")?;
            set_experimental_feature(&feature, is_true(&enabled))
        }
        other => Err(CoreError::new(format!("unsupported experimental command: {other}")).into()),
    }
}

fn experimental_state() -> Result<()> {
    let features = EXPERIMENTAL_FEATURES
        .iter()
        .map(|(id, name, description, tab)| {
            format!(
                "{{\"id\":{},\"name\":{},\"description\":{},\"tab\":{},\"enabled\":{},\"status\":{},\"health\":{}}}",
                json_string(id),
                json_string(name),
                json_string(description),
                json_string(tab),
                json_bool(experimental_feature_enabled(id)),
                json_string(&experimental_feature_status(id)),
                json_string(&experimental_feature_health(id))
            )
        })
        .collect::<Vec<_>>()
        .join(",");
    println!(
        "{{\"success\":true,\"path\":{},\"features\":[{features}]}}",
        json_string_path(&experimental_features_file())
    );
    Ok(())
}

fn set_experimental_feature(feature: &str, enabled: bool) -> Result<()> {
    validate_experimental_feature(feature)?;
    let file = experimental_features_file();
    if let Some(parent) = file.parent() {
        fs::create_dir_all(parent)?;
    }
    let mut entries = read_experimental_features();
    entries.insert(feature.to_string(), enabled);
    let mut lines = entries
        .iter()
        .map(|(key, value)| format!("{key}={}", if *value { "1" } else { "0" }))
        .collect::<Vec<_>>();
    lines.sort();
    fs::write(&file, format!("{}\n", lines.join("\n")))?;
    record_capability_event(
        "experimental-feature-set",
        feature,
        if enabled { "enabled" } else { "disabled" },
        true,
    )?;
    experimental_state()
}

fn validate_experimental_feature(feature: &str) -> Result<()> {
    if EXPERIMENTAL_FEATURES
        .iter()
        .any(|(id, _, _, _)| *id == feature)
    {
        Ok(())
    } else {
        Err(CoreError::new(format!("unsupported experimental feature: {feature}")).into())
    }
}

fn experimental_feature_status(feature: &str) -> String {
    if experimental_feature_enabled(feature) {
        "experimental-enabled".to_string()
    } else {
        "experimental-disabled".to_string()
    }
}

fn experimental_feature_health(feature: &str) -> String {
    if experimental_feature_enabled(feature) {
        "active".to_string()
    } else {
        "disabled".to_string()
    }
}

fn experimental_feature_enabled(feature: &str) -> bool {
    read_experimental_features()
        .get(feature)
        .copied()
        .unwrap_or(false)
}

fn read_experimental_features() -> HashMap<String, bool> {
    fs::read_to_string(experimental_features_file())
        .map(|contents| {
            contents
                .lines()
                .filter_map(|line| {
                    let (key, value) = line.split_once('=')?;
                    if validate_experimental_feature(key).is_ok() {
                        Some((key.to_string(), is_true(value)))
                    } else {
                        None
                    }
                })
                .collect()
        })
        .unwrap_or_default()
}

fn desktop_pilot(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => desktop_pilot_state(),
        "observe" => desktop_pilot_observe(),
        "plan" => {
            let goal = require_arg(args, "--goal")?;
            let expected = arg_value(args, "--expected").unwrap_or_default();
            let falsifier = arg_value(args, "--falsifier").unwrap_or_default();
            desktop_pilot_plan(&goal, &expected, &falsifier)
        }
        "act" => {
            let action = require_arg(args, "--action")?;
            let expected = arg_value(args, "--expected").unwrap_or_default();
            desktop_pilot_act(&action, args, &expected)
        }
        "verify" => {
            let prediction_id = arg_value(args, "--prediction-id").unwrap_or_default();
            let outcome = require_arg(args, "--outcome")?;
            let evidence = arg_value(args, "--evidence").unwrap_or_default();
            desktop_pilot_verify(&prediction_id, &outcome, &evidence)
        }
        "audit" => print_file_as_json_lines(&desktop_pilot_file(), "events"),
        other => Err(CoreError::new(format!("unsupported desktop-pilot command: {other}")).into()),
    }
}

fn desktop_pilot_state() -> Result<()> {
    let enabled = experimental_feature_enabled("desktop_pilot");
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"mode\":\"observe-plan-act-verify\",\"actions\":[\"observe\",\"plan\",\"act\",\"verify\",\"audit\"],\"write_policy\":\"one-bounded-action-then-verify\",\"primitive_actions\":[\"open-url\",\"open-app\",\"reveal-path\",\"type-text\",\"set-focused-value\",\"click\",\"click-label\",\"scroll\",\"keystroke\"]}}",
        json_bool(enabled),
        json_string_path(&desktop_pilot_file())
    );
    Ok(())
}

fn desktop_pilot_observe() -> Result<()> {
    let id = new_id("pilot-observe");
    let snapshot = desktop_snapshot_file()?
        .map(|(path, _method)| path.display().to_string())
        .unwrap_or_default();
    append_jsonl(
        &desktop_pilot_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"desktop-pilot-observation\",\"snapshot_path\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(&snapshot),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"snapshot_path\":{},\"next\":\"plan\"}}",
        json_string(&id),
        json_string(&snapshot)
    );
    Ok(())
}

fn desktop_pilot_plan(goal: &str, expected: &str, falsifier: &str) -> Result<()> {
    reject_control_value(goal, "pilot goal")?;
    let id = new_id("pilot-plan");
    append_jsonl(
        &desktop_pilot_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"desktop-pilot-plan\",\"goal\":{},\"expected\":{},\"falsifier\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(goal),
            json_string(expected),
            json_string(falsifier),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"next\":\"act\"}}",
        json_string(&id)
    );
    Ok(())
}

fn desktop_pilot_act(action: &str, args: &[String], expected: &str) -> Result<()> {
    if !experimental_feature_enabled("desktop_pilot") {
        return Err(CoreError::new("desktop pilot is disabled in Experimental preferences").into());
    }
    let action_id = new_id("pilot-act");
    let success = match action {
        "open-url" => desktop_open_url_apply(&require_arg(args, "--url")?)?,
        "open-app" => desktop_open_app_apply(&require_arg(args, "--name")?)?,
        "reveal-path" => desktop_reveal_path_apply(&require_arg(args, "--path")?)?,
        "type-text" => desktop_type_text_apply(&require_arg(args, "--text")?)?,
        "set-focused-value" => {
            let app = arg_value(args, "--app");
            desktop_set_focused_value_apply(&require_arg(args, "--text")?, app.as_deref())?
        }
        "click" => {
            desktop_click_apply(require_i32_arg(args, "--x")?, require_i32_arg(args, "--y")?)?
        }
        "click-label" => {
            let app = arg_value(args, "--app");
            desktop_click_label_apply(&require_arg(args, "--label")?, app.as_deref())?
        }
        "scroll" => desktop_scroll_apply(require_i32_arg(args, "--amount")?)?,
        "keystroke" => desktop_keystroke_apply(&require_arg(args, "--key")?)?,
        _ => {
            return Err(
                CoreError::new(format!("unsupported desktop pilot action: {action}")).into(),
            )
        }
    };
    append_jsonl(
        &desktop_pilot_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"desktop-pilot-action\",\"action\":{},\"expected\":{},\"success\":{},\"created_at\":{}}}",
            json_string(&action_id),
            json_string(action),
            json_string(expected),
            json_bool(success),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":{},\"id\":{},\"action\":{},\"next\":\"verify\"}}",
        json_bool(success),
        json_string(&action_id),
        json_string(action)
    );
    Ok(())
}

fn desktop_pilot_verify(prediction_id: &str, outcome: &str, evidence: &str) -> Result<()> {
    reject_control_value(outcome, "pilot verification outcome")?;
    let id = new_id("pilot-verify");
    append_jsonl(
        &desktop_pilot_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"desktop-pilot-verification\",\"prediction_id\":{},\"outcome\":{},\"evidence\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(prediction_id),
            json_string(outcome),
            json_string(evidence),
            json_string(&timestamp_string())
        ),
    )?;
    println!("{{\"success\":true,\"id\":{}}}", json_string(&id));
    Ok(())
}

fn verification(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => verification_state(),
        "predict" => {
            let claim = require_arg(args, "--claim")?;
            let expected = require_arg(args, "--expected")?;
            let falsifier = arg_value(args, "--falsifier").unwrap_or_default();
            let scope = arg_value(args, "--scope").unwrap_or_else(|| "run".to_string());
            verification_predict(&scope, &claim, &expected, &falsifier)
        }
        "record" => {
            let prediction_id = arg_value(args, "--prediction-id").unwrap_or_default();
            let outcome = require_arg(args, "--outcome")?;
            let evidence = arg_value(args, "--evidence").unwrap_or_default();
            verification_record(&prediction_id, &outcome, &evidence)
        }
        "audit" => print_file_as_json_lines(&verification_file(), "events"),
        other => Err(CoreError::new(format!("unsupported verification command: {other}")).into()),
    }
}

fn verification_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"record_model\":\"claim-expected-falsifier-outcome-evidence\",\"commands\":[\"predict\",\"record\",\"audit\"]}}",
        json_bool(experimental_feature_enabled("verification_policy")),
        json_string_path(&verification_file())
    );
    Ok(())
}

fn verification_predict(scope: &str, claim: &str, expected: &str, falsifier: &str) -> Result<()> {
    reject_control_value(scope, "verification scope")?;
    reject_control_value(claim, "verification claim")?;
    reject_control_value(expected, "verification expected observation")?;
    let id = new_id("verify-pred");
    append_jsonl(
        &verification_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"verification-prediction\",\"scope\":{},\"claim\":{},\"expected\":{},\"falsifier\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(scope),
            json_string(claim),
            json_string(expected),
            json_string(falsifier),
            json_string(&timestamp_string())
        ),
    )?;
    println!("{{\"success\":true,\"id\":{}}}", json_string(&id));
    Ok(())
}

fn verification_record(prediction_id: &str, outcome: &str, evidence: &str) -> Result<()> {
    reject_control_value(outcome, "verification outcome")?;
    let id = new_id("verify-out");
    append_jsonl(
        &verification_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"verification-outcome\",\"prediction_id\":{},\"outcome\":{},\"evidence\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(prediction_id),
            json_string(outcome),
            json_string(evidence),
            json_string(&timestamp_string())
        ),
    )?;
    println!("{{\"success\":true,\"id\":{}}}", json_string(&id));
    Ok(())
}

fn cognitive_workspace(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => cognitive_workspace_state(),
        "publish" => {
            let kind = require_arg(args, "--kind")?;
            let summary = require_arg(args, "--summary")?;
            let evidence = arg_value(args, "--evidence").unwrap_or_default();
            let workspace_id = arg_value(args, "--workspace-id").unwrap_or_default();
            let conversation_id = arg_value(args, "--conversation-id").unwrap_or_default();
            cognitive_workspace_publish(&kind, &summary, &evidence, &workspace_id, &conversation_id)
        }
        "list" => cognitive_workspace_list(),
        "audit" => print_file_as_json_lines(&cognitive_workspace_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported cognitive-workspace command: {other}")).into())
        }
    }
}

fn cognitive_workspace_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"entry_kinds\":[\"hypothesis\",\"evidence\",\"blocker\",\"tool-request\",\"decision\",\"risk\"],\"visibility\":\"typed-operational-state-not-hidden-reasoning\"}}",
        json_bool(experimental_feature_enabled("cognitive_workspace")),
        json_string_path(&cognitive_workspace_file())
    );
    Ok(())
}

fn cognitive_workspace_publish(
    kind: &str,
    summary: &str,
    evidence: &str,
    workspace_id: &str,
    conversation_id: &str,
) -> Result<()> {
    if !experimental_feature_enabled("cognitive_workspace") {
        return Err(
            CoreError::new("cognitive workspace is disabled in Experimental preferences").into(),
        );
    }
    validate_workspace_entry_kind(kind)?;
    reject_control_value(summary, "cognitive workspace summary")?;
    let id = new_id("workspace");
    append_jsonl(
        &cognitive_workspace_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"cognitive-workspace-entry\",\"entry_kind\":{},\"summary\":{},\"evidence\":{},\"workspace_id\":{},\"conversation_id\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(kind),
            json_string(summary),
            json_string(evidence),
            json_string(workspace_id),
            json_string(conversation_id),
            json_string(&timestamp_string())
        ),
    )?;
    println!("{{\"success\":true,\"id\":{}}}", json_string(&id));
    Ok(())
}

fn cognitive_workspace_list() -> Result<()> {
    let entries = fs::read_to_string(cognitive_workspace_file())
        .map(|contents| {
            contents
                .lines()
                .rev()
                .take(40)
                .map(str::to_string)
                .collect::<Vec<_>>()
        })
        .unwrap_or_default();
    print_json_line_array("entries", &entries)
}

fn validate_workspace_entry_kind(kind: &str) -> Result<()> {
    match kind {
        "hypothesis" | "evidence" | "blocker" | "tool-request" | "decision" | "risk" => Ok(()),
        _ => Err(CoreError::new(format!(
            "unsupported cognitive workspace entry kind: {kind}"
        ))
        .into()),
    }
}

const REASONING_POLICIES: &[(&str, &str, &str, &str, u8, bool, bool, bool)] = &[
    ("fast", "Fast", "short", "low", 0, false, false, false),
    (
        "balanced", "Balanced", "standard", "medium", 1, false, false, false,
    ),
    ("deep", "Deep", "long", "high", 1, true, false, false),
    ("verify", "Verify", "long", "high", 2, true, true, false),
    (
        "debate",
        "Debate",
        "long",
        "extra-high",
        2,
        true,
        true,
        false,
    ),
    (
        "formalize",
        "Formalize",
        "long",
        "extra-high",
        2,
        true,
        true,
        false,
    ),
    (
        "computer-pilot",
        "Computer Pilot",
        "long",
        "high",
        2,
        true,
        true,
        true,
    ),
];

fn reasoning_policy(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => reasoning_policy_state(),
        "resolve" => {
            let policy = arg_value(args, "--policy").unwrap_or_else(|| default_reasoning_policy());
            reasoning_policy_resolve(&policy)
        }
        "set-default" => {
            let policy = require_arg(args, "--policy")?;
            set_default_reasoning_policy(&policy)
        }
        other => {
            Err(CoreError::new(format!("unsupported reasoning-policy command: {other}")).into())
        }
    }
}

fn reasoning_policy_state() -> Result<()> {
    let policies_json = REASONING_POLICIES
        .iter()
        .map(reasoning_policy_json)
        .collect::<Vec<_>>()
        .join(",");
    println!(
        "{{\"success\":true,\"default_policy\":{},\"path\":{},\"policies\":[{policies_json}]}}",
        json_string(&default_reasoning_policy()),
        json_string_path(&reasoning_policy_file())
    );
    Ok(())
}

fn reasoning_policy_resolve(policy: &str) -> Result<()> {
    let resolved = canonical_reasoning_policy(policy)?;
    println!(
        "{{\"success\":true,\"policy\":{}}}",
        reasoning_policy_json(&resolved)
    );
    Ok(())
}

fn set_default_reasoning_policy(policy: &str) -> Result<()> {
    let resolved = canonical_reasoning_policy(policy)?;
    if let Some(parent) = reasoning_policy_file().parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(
        &reasoning_policy_file(),
        format!("default_policy={}\n", resolved.0),
    )?;
    reasoning_policy_state()
}

fn default_reasoning_policy() -> String {
    fs::read_to_string(reasoning_policy_file())
        .ok()
        .and_then(|contents| {
            contents.lines().find_map(|line| {
                let (key, value) = line.split_once('=')?;
                if key == "default_policy" && canonical_reasoning_policy(value).is_ok() {
                    Some(value.to_string())
                } else {
                    None
                }
            })
        })
        .unwrap_or_else(|| "balanced".to_string())
}

fn canonical_reasoning_policy(
    policy: &str,
) -> Result<(
    &'static str,
    &'static str,
    &'static str,
    &'static str,
    u8,
    bool,
    bool,
    bool,
)> {
    REASONING_POLICIES
        .iter()
        .copied()
        .find(|entry| entry.0 == policy)
        .ok_or_else(|| CoreError::new(format!("unsupported reasoning policy: {policy}")).into())
}

fn reasoning_policy_json(policy: &(&str, &str, &str, &str, u8, bool, bool, bool)) -> String {
    format!(
        "{{\"id\":{},\"label\":{},\"compute_budget\":{},\"reasoning_effort\":{},\"verifier_count\":{},\"use_workspace\":{},\"use_verification\":{},\"desktop_pilot_careful\":{}}}",
        json_string(policy.0),
        json_string(policy.1),
        json_string(policy.2),
        json_string(policy.3),
        policy.4,
        json_bool(policy.5),
        json_bool(policy.6),
        json_bool(policy.7)
    )
}

fn memory_evolution(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => memory_evolution_state(),
        "propose" => {
            if !experimental_feature_enabled("memory_evolution") {
                return Err(CoreError::new(
                    "memory evolution is disabled in Experimental preferences",
                )
                .into());
            }
            let source = arg_value(args, "--source").unwrap_or_else(|| "run".to_string());
            let summary = require_arg(args, "--summary")?;
            let confidence = arg_value(args, "--confidence").unwrap_or_else(|| "0.50".to_string());
            memory_evolution_propose(&source, &summary, &confidence)
        }
        "list" => print_file_as_json_lines(&memory_evolution_file(), "proposals"),
        "audit" => print_file_as_json_lines(&memory_evolution_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported memory-evolution command: {other}")).into())
        }
    }
}

fn memory_evolution_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"mode\":\"shadow-proposals\",\"promotion\":\"operator-or-benchmark-gated\"}}",
        json_bool(experimental_feature_enabled("memory_evolution")),
        json_string_path(&memory_evolution_file())
    );
    Ok(())
}

fn memory_evolution_propose(source: &str, summary: &str, confidence: &str) -> Result<()> {
    reject_control_value(source, "memory evolution source")?;
    reject_control_value(summary, "memory evolution summary")?;
    reject_decimalish(confidence, "memory evolution confidence")?;
    let id = new_id("mem-evo");
    append_jsonl(
        &memory_evolution_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"memory-evolution-proposal\",\"source\":{},\"summary\":{},\"confidence\":{},\"promotion_state\":\"shadow\",\"created_at\":{}}}",
            json_string(&id),
            json_string(source),
            json_string(summary),
            json_string(confidence),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"promotion_state\":\"shadow\"}}",
        json_string(&id)
    );
    Ok(())
}

fn knowledge_ingest(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => knowledge_ingest_state(),
        "ingest" => {
            if !experimental_feature_enabled("knowledge_graph_ingest") {
                return Err(CoreError::new(
                    "knowledge graph ingest is disabled in Self-improve preferences",
                )
                .into());
            }
            let source = require_arg(args, "--source")?;
            let title = require_arg(args, "--title")?;
            let content = require_arg(args, "--content")?;
            knowledge_ingest_record(&source, &title, &content)
        }
        "list" => print_file_as_json_lines(&knowledge_ingest_file(), "objects"),
        "audit" => print_file_as_json_lines(&knowledge_ingest_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported knowledge-ingest command: {other}")).into())
        }
    }
}

fn knowledge_ingest_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"object_model\":\"claims-evidence-methods-contradictions-mechanisms\"}}",
        json_bool(experimental_feature_enabled("knowledge_graph_ingest")),
        json_string_path(&knowledge_ingest_file())
    );
    Ok(())
}

fn knowledge_ingest_record(source: &str, title: &str, content: &str) -> Result<()> {
    reject_control_value(source, "knowledge source")?;
    reject_control_value(title, "knowledge title")?;
    reject_control_value(content, "knowledge content")?;
    let id = new_id("knowledge");
    let claims = extract_claims(content, 6)
        .into_iter()
        .map(|claim| json_string(&claim))
        .collect::<Vec<_>>()
        .join(",");
    append_jsonl(
        &knowledge_ingest_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"knowledge-object\",\"source\":{},\"title\":{},\"claims\":[{}],\"created_at\":{}}}",
            json_string(&id),
            json_string(source),
            json_string(title),
            claims,
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"claims\":{}}}",
        json_string(&id),
        claims_count(content, 6)
    );
    Ok(())
}

fn extract_claims(content: &str, limit: usize) -> Vec<String> {
    content
        .split(['\n', '.', ';'])
        .filter_map(|part| {
            let cleaned = clean_context_line(part);
            if cleaned.len() >= 12 {
                Some(cleaned)
            } else {
                None
            }
        })
        .take(limit)
        .collect()
}

fn claims_count(content: &str, limit: usize) -> usize {
    extract_claims(content, limit).len()
}

fn reject_decimalish(value: &str, label: &str) -> Result<()> {
    if value.is_empty()
        || value.len() > 16
        || value.contains('\n')
        || value.contains('\r')
        || value.chars().any(|ch| !ch.is_ascii_digit() && ch != '.')
    {
        return Err(CoreError::new(format!("invalid {label}")).into());
    }
    Ok(())
}

fn formal_check(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => formal_check_state(),
        "check" => {
            if !experimental_feature_enabled("formal_check") {
                return Err(
                    CoreError::new("formal check is disabled in Experimental preferences").into(),
                );
            }
            let scope = arg_value(args, "--scope").unwrap_or_else(|| "run".to_string());
            let invariant = require_arg(args, "--invariant")?;
            let subject = require_arg(args, "--subject")?;
            let claim = require_arg(args, "--claim")?;
            let expected = require_arg(args, "--expected")?;
            formal_check_record(&scope, &invariant, &subject, &claim, &expected)
        }
        "list" => print_file_as_json_lines(&formal_check_file(), "checks"),
        "audit" => print_file_as_json_lines(&formal_check_file(), "events"),
        other => Err(CoreError::new(format!("unsupported formal-check command: {other}")).into()),
    }
}

fn formal_check_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"mode\":\"narrow-invariant-checks\",\"commands\":[\"check\",\"list\",\"audit\"]}}",
        json_bool(experimental_feature_enabled("formal_check")),
        json_string_path(&formal_check_file())
    );
    Ok(())
}

fn formal_check_record(
    scope: &str,
    invariant: &str,
    subject: &str,
    claim: &str,
    expected: &str,
) -> Result<()> {
    reject_control_value(scope, "formal check scope")?;
    reject_control_value(invariant, "formal check invariant")?;
    reject_control_value(subject, "formal check subject")?;
    reject_control_value(claim, "formal check claim")?;
    reject_control_value(expected, "formal check expected")?;
    let status = if claim.contains(expected) {
        "passed"
    } else {
        "needs-review"
    };
    let id = new_id("formal");
    append_jsonl(
        &formal_check_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"formal-check\",\"scope\":{},\"invariant\":{},\"subject\":{},\"claim\":{},\"expected\":{},\"status\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(scope),
            json_string(invariant),
            json_string(subject),
            json_string(claim),
            json_string(expected),
            json_string(status),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"status\":{}}}",
        json_string(&id),
        json_string(status)
    );
    Ok(())
}

fn run_interpretability(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => run_interpretability_state(),
        "report" => {
            if !experimental_feature_enabled("run_interpretability") {
                return Err(CoreError::new(
                    "run interpretability is disabled in Experimental preferences",
                )
                .into());
            }
            let run_id = require_arg(args, "--run-id")?;
            let outcome = require_arg(args, "--outcome")?;
            let failure_mode = arg_value(args, "--failure-mode").unwrap_or_else(|| {
                if outcome == "passed" || outcome == "success" {
                    "success".to_string()
                } else {
                    "unknown".to_string()
                }
            });
            let evidence = require_arg(args, "--evidence")?;
            run_interpretability_report(&run_id, &outcome, &failure_mode, &evidence)
        }
        "list" => print_file_as_json_lines(&run_interpretability_file(), "reports"),
        "audit" => print_file_as_json_lines(&run_interpretability_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported run-interpretability command: {other}")).into())
        }
    }
}

fn run_interpretability_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"failure_modes\":[\"success\",\"perception\",\"planning\",\"execution\",\"stale-state\",\"model-reasoning\",\"unknown\"],\"report_model\":\"outcome-failure-mode-evidence\"}}",
        json_bool(experimental_feature_enabled("run_interpretability")),
        json_string_path(&run_interpretability_file())
    );
    Ok(())
}

fn run_interpretability_report(
    run_id: &str,
    outcome: &str,
    failure_mode: &str,
    evidence: &str,
) -> Result<()> {
    reject_control_value(run_id, "run interpretability run id")?;
    reject_control_value(outcome, "run interpretability outcome")?;
    validate_failure_mode(failure_mode)?;
    reject_control_value(evidence, "run interpretability evidence")?;
    let id = new_id("interp");
    append_jsonl(
        &run_interpretability_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"run-interpretability-report\",\"run_id\":{},\"outcome\":{},\"failure_mode\":{},\"evidence\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(run_id),
            json_string(outcome),
            json_string(failure_mode),
            json_string(evidence),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"failure_mode\":{}}}",
        json_string(&id),
        json_string(failure_mode)
    );
    Ok(())
}

fn validate_failure_mode(mode: &str) -> Result<()> {
    match mode {
        "success" | "perception" | "planning" | "execution" | "stale-state" | "model-reasoning"
        | "unknown" => Ok(()),
        _ => Err(CoreError::new(format!("unsupported run failure mode: {mode}")).into()),
    }
}

fn harness_evolution(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => harness_evolution_state(),
        "propose" => {
            if !experimental_feature_enabled("harness_evolution") {
                return Err(CoreError::new(
                    "harness evolution is disabled in Experimental preferences",
                )
                .into());
            }
            let candidate = require_arg(args, "--candidate")?;
            let rationale = require_arg(args, "--rationale")?;
            let metric = arg_value(args, "--metric").unwrap_or_else(|| "unscored".to_string());
            harness_evolution_propose(&candidate, &rationale, &metric)
        }
        "promote" => {
            if !experimental_feature_enabled("harness_evolution") {
                return Err(CoreError::new(
                    "harness evolution is disabled in Experimental preferences",
                )
                .into());
            }
            let id = require_arg(args, "--id")?;
            let state = require_arg(args, "--state")?;
            let evidence = require_arg(args, "--evidence")?;
            harness_evolution_promote(&id, &state, &evidence)
        }
        "list" => print_file_as_json_lines(&harness_evolution_file(), "candidates"),
        "audit" => print_file_as_json_lines(&harness_evolution_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported harness-evolution command: {other}")).into())
        }
    }
}

fn harness_evolution_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"states\":[\"proposed\",\"trial\",\"shadow\",\"active\",\"adopted\",\"archived\"],\"promotion_model\":\"rollbackable-candidates\"}}",
        json_bool(experimental_feature_enabled("harness_evolution")),
        json_string_path(&harness_evolution_file())
    );
    Ok(())
}

fn harness_evolution_propose(candidate: &str, rationale: &str, metric: &str) -> Result<()> {
    reject_control_value(candidate, "harness candidate")?;
    reject_control_value(rationale, "harness rationale")?;
    reject_control_value(metric, "harness metric")?;
    let id = new_id("harness");
    append_jsonl(
        &harness_evolution_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"harness-candidate\",\"candidate\":{},\"rationale\":{},\"metric\":{},\"state\":\"proposed\",\"created_at\":{}}}",
            json_string(&id),
            json_string(candidate),
            json_string(rationale),
            json_string(metric),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"state\":\"proposed\"}}",
        json_string(&id)
    );
    Ok(())
}

fn harness_evolution_promote(id: &str, state: &str, evidence: &str) -> Result<()> {
    reject_control_value(id, "harness candidate id")?;
    validate_harness_state(state)?;
    reject_control_value(evidence, "harness promotion evidence")?;
    append_jsonl(
        &harness_evolution_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"harness-promotion\",\"candidate_id\":{},\"state\":{},\"evidence\":{},\"created_at\":{}}}",
            json_string(&new_id("harness-promote")),
            json_string(id),
            json_string(state),
            json_string(evidence),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"state\":{}}}",
        json_string(id),
        json_string(state)
    );
    Ok(())
}

fn validate_harness_state(state: &str) -> Result<()> {
    match state {
        "proposed" | "trial" | "shadow" | "active" | "adopted" | "archived" => Ok(()),
        _ => Err(CoreError::new(format!("unsupported harness state: {state}")).into()),
    }
}

fn model_faculty(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => model_faculty_state(),
        "register" => {
            if !experimental_feature_enabled("model_faculty_lab") {
                return Err(CoreError::new(
                    "model faculty lab is disabled in Experimental preferences",
                )
                .into());
            }
            let faculty = require_arg(args, "--faculty")?;
            let provider = require_arg(args, "--provider")?;
            let purpose = require_arg(args, "--purpose")?;
            let risk = arg_value(args, "--risk").unwrap_or_else(|| "experimental".to_string());
            model_faculty_register(&faculty, &provider, &purpose, &risk)
        }
        "list" => print_file_as_json_lines(&model_faculty_file(), "faculties"),
        "audit" => print_file_as_json_lines(&model_faculty_file(), "events"),
        other => Err(CoreError::new(format!("unsupported model-faculty command: {other}")).into()),
    }
}

fn model_faculty_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"policy\":\"explicit-provider-and-purpose-required\",\"hidden_model_overrides\":false}}",
        json_bool(experimental_feature_enabled("model_faculty_lab")),
        json_string_path(&model_faculty_file())
    );
    Ok(())
}

fn model_faculty_register(faculty: &str, provider: &str, purpose: &str, risk: &str) -> Result<()> {
    reject_control_value(faculty, "model faculty")?;
    reject_control_value(provider, "model provider")?;
    reject_control_value(purpose, "model faculty purpose")?;
    reject_control_value(risk, "model faculty risk")?;
    let id = new_id("faculty");
    append_jsonl(
        &model_faculty_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"model-faculty\",\"faculty\":{},\"provider\":{},\"purpose\":{},\"risk\":{},\"created_at\":{}}}",
            json_string(&id),
            json_string(faculty),
            json_string(provider),
            json_string(purpose),
            json_string(risk),
            json_string(&timestamp_string())
        ),
    )?;
    println!("{{\"success\":true,\"id\":{}}}", json_string(&id));
    Ok(())
}

fn artifact_regenerator(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => artifact_regenerator_state(),
        "propose" => {
            if !experimental_feature_enabled("artifact_regenerator") {
                return Err(CoreError::new(
                    "artifact regenerator is disabled in Experimental preferences",
                )
                .into());
            }
            let artifact = require_arg(args, "--artifact")?;
            let intent = require_arg(args, "--intent")?;
            let faculty = require_arg(args, "--faculty")?;
            let provider = require_arg(args, "--provider")?;
            artifact_regenerator_propose(&artifact, &intent, &faculty, &provider)
        }
        "list" => print_file_as_json_lines(&artifact_regenerator_file(), "proposals"),
        "audit" => print_file_as_json_lines(&artifact_regenerator_file(), "events"),
        other => {
            Err(CoreError::new(format!("unsupported artifact-regenerator command: {other}")).into())
        }
    }
}

fn artifact_regenerator_state() -> Result<()> {
    println!(
        "{{\"success\":true,\"enabled\":{},\"path\":{},\"policy\":\"proposal-only-explicit-specialist-faculty\",\"commands\":[\"propose\",\"list\",\"audit\"]}}",
        json_bool(experimental_feature_enabled("artifact_regenerator")),
        json_string_path(&artifact_regenerator_file())
    );
    Ok(())
}

fn artifact_regenerator_propose(
    artifact: &str,
    intent: &str,
    faculty: &str,
    provider: &str,
) -> Result<()> {
    reject_control_value(artifact, "artifact target")?;
    reject_control_value(intent, "artifact revision intent")?;
    reject_control_value(faculty, "artifact specialist faculty")?;
    reject_control_value(provider, "artifact specialist provider")?;
    let id = new_id("artifact-rewrite");
    append_jsonl(
        &artifact_regenerator_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"artifact-regeneration-proposal\",\"artifact\":{},\"intent\":{},\"faculty\":{},\"provider\":{},\"state\":\"proposed\",\"created_at\":{}}}",
            json_string(&id),
            json_string(artifact),
            json_string(intent),
            json_string(faculty),
            json_string(provider),
            json_string(&timestamp_string())
        ),
    )?;
    println!(
        "{{\"success\":true,\"id\":{},\"state\":\"proposed\"}}",
        json_string(&id)
    );
    Ok(())
}

fn relevant_memories(prompt: &str, limit: usize) -> Vec<MemoryRecord> {
    let prompt_terms = prompt_terms(prompt);
    let mut scored = active_memory_records(&load_memory_records())
        .into_iter()
        .rev()
        .filter_map(|record| {
            let haystack =
                format!("{} {} {}", record.scope, record.source, record.text).to_ascii_lowercase();
            let score = prompt_terms
                .iter()
                .filter(|term| haystack.contains(term.as_str()))
                .count();
            if score > 0 || prompt_terms.is_empty() {
                Some((score, record))
            } else {
                None
            }
        })
        .collect::<Vec<_>>();
    scored.sort_by(|left, right| right.0.cmp(&left.0));
    scored
        .into_iter()
        .map(|(_, record)| record)
        .take(limit)
        .collect()
}

fn prompt_terms(prompt: &str) -> Vec<String> {
    let mut terms = prompt
        .split(|ch: char| !ch.is_ascii_alphanumeric())
        .filter_map(|term| {
            let normalized = term.to_ascii_lowercase();
            if normalized.len() >= 4 {
                Some(normalized)
            } else {
                None
            }
        })
        .collect::<Vec<_>>();
    terms.sort();
    terms.dedup();
    terms
}

fn clean_context_line(value: &str) -> String {
    let mut cleaned = value.split_whitespace().collect::<Vec<_>>().join(" ");
    if cleaned.len() > 260 {
        cleaned.truncate(257);
        cleaned.push_str("...");
    }
    cleaned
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
        "review" => memory_review(),
        "list" => memory_list(),
        "audit" => print_file_as_json_lines(&memory_file(), "memory_events"),
        other => Err(CoreError::new(format!("unsupported memory command: {other}")).into()),
    }
}

fn memory_state() -> Result<()> {
    let file = memory_file();
    let records = load_memory_records();
    let active = active_memory_records(&records);
    let proposed = records
        .iter()
        .filter(|record| record.status == "proposed")
        .count();
    println!(
        "{{\"success\":true,\"path\":{},\"records\":{},\"active_records\":{},\"proposed_records\":{},\"scope_model\":[\"global\",\"workspace\",\"conversation\",\"agent\"],\"write_policy\":\"propose-then-commit-for-sensitive-facts\"}}",
        json_string_path(&file),
        records.len(),
        active.len(),
        proposed
    );
    Ok(())
}

fn memory_search(query: &str) -> Result<()> {
    let query_lower = query.to_ascii_lowercase();
    let mut matches = active_memory_records(&load_memory_records())
        .into_iter()
        .rev()
        .filter(|record| {
            query.is_empty()
                || record.text.to_ascii_lowercase().contains(&query_lower)
                || record.scope.to_ascii_lowercase().contains(&query_lower)
                || record.source.to_ascii_lowercase().contains(&query_lower)
        })
        .take(20)
        .map(|record| record.to_json())
        .collect::<Vec<_>>();
    matches.reverse();
    print_json_line_array("matches", &matches)
}

fn memory_review() -> Result<()> {
    let forgotten = forgotten_memory_ids(&load_memory_records());
    let records = load_memory_records()
        .into_iter()
        .filter(|record| record.status == "proposed" && !forgotten.contains(&record.id))
        .map(|record| record.to_json())
        .collect::<Vec<_>>();
    print_json_line_array("proposals", &records)
}

fn memory_list() -> Result<()> {
    let records = active_memory_records(&load_memory_records())
        .into_iter()
        .map(|record| record.to_json())
        .collect::<Vec<_>>();
    print_json_line_array("memories", &records)
}

#[derive(Clone, Debug, Eq, PartialEq)]
struct MemoryRecord {
    id: String,
    status: String,
    scope: String,
    source: String,
    text: String,
    created_at: String,
}

impl MemoryRecord {
    fn from_json_line(line: &str) -> Option<Self> {
        if json_field(line, "kind").as_deref() != Some("memory") {
            return None;
        }
        Some(Self {
            id: json_field(line, "id")?,
            status: json_field(line, "status").unwrap_or_default(),
            scope: json_field(line, "scope").unwrap_or_default(),
            source: json_field(line, "source").unwrap_or_default(),
            text: json_field(line, "text").unwrap_or_default(),
            created_at: json_field(line, "created_at").unwrap_or_default(),
        })
    }

    fn to_json(&self) -> String {
        format!(
            "{{\"id\":{},\"kind\":\"memory\",\"status\":{},\"scope\":{},\"source\":{},\"text\":{},\"created_at\":{}}}",
            json_string(&self.id),
            json_string(&self.status),
            json_string(&self.scope),
            json_string(&self.source),
            json_string(&self.text),
            json_string(&self.created_at)
        )
    }
}

fn load_memory_records() -> Vec<MemoryRecord> {
    fs::read_to_string(memory_file())
        .map(|contents| {
            contents
                .lines()
                .filter_map(MemoryRecord::from_json_line)
                .collect()
        })
        .unwrap_or_default()
}

fn forgotten_memory_ids(records: &[MemoryRecord]) -> HashSet<String> {
    records
        .iter()
        .filter(|record| record.status == "forgotten")
        .map(|record| record.text.clone())
        .collect()
}

fn active_memory_records(records: &[MemoryRecord]) -> Vec<MemoryRecord> {
    let forgotten = forgotten_memory_ids(records);
    records
        .iter()
        .filter(|record| record.status == "accepted" && !forgotten.contains(&record.id))
        .cloned()
        .collect()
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
        "inspect" => {
            let id = require_arg(args, "--id")?;
            image_inspect(&id)
        }
        "configure" => {
            let command = arg_value(args, "--command").unwrap_or_default();
            image_configure(&command)
        }
        "clear-config" => image_clear_config(),
        "generate" => {
            let prompt = require_arg(args, "--prompt")?;
            let size = arg_value(args, "--size").unwrap_or_else(|| "1024x1024".to_string());
            image_generate(&prompt, &size)
        }
        other => Err(CoreError::new(format!("unsupported image command: {other}")).into()),
    }
}

fn image_inspect(id: &str) -> Result<()> {
    let artifacts = fs::read_to_string(artifact_index_file()).unwrap_or_default();
    for line in artifacts.lines() {
        if json_field(line, "id").as_deref() == Some(id) {
            println!("{{\"success\":true,\"artifact\":{line}}}");
            return Ok(());
        }
    }
    println!(
        "{{\"success\":false,\"error\":\"image artifact not found\",\"id\":{}}}",
        json_string(id)
    );
    Ok(())
}

fn image_status() -> Result<()> {
    let configured_command = configured_image_command();
    let command_provider = env::var("ARTIFICER_IMAGE_GENERATION_COMMAND")
        .ok()
        .filter(|value| !value.trim().is_empty())
        .or_else(|| configured_command.clone());
    let fake_provider = env_truthy("ARTIFICER_IMAGE_GENERATION_FAKE");
    let provider = if command_provider.is_some() {
        "command"
    } else if fake_provider {
        "built-in-svg-mockup"
    } else {
        "none"
    };
    println!(
        "{{\"success\":true,\"available\":{},\"provider\":{},\"command\":{},\"configured\":{},\"artifact_root\":{},\"policy\":\"local-provider-or-explicit-command-adapter\"}}",
        if provider == "none" { "false" } else { "true" },
        json_string(provider),
        json_string(&command_provider.unwrap_or_default()),
        if configured_command.is_some() { "true" } else { "false" },
        json_string_path(&image_dir())
    );
    Ok(())
}

fn image_configure(command: &str) -> Result<()> {
    reject_provider_command(command)?;
    let file = image_provider_file();
    if let Some(parent) = file.parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(&file, format!("command={}\n", env_escape(command)))?;
    println!(
        "{{\"success\":true,\"provider\":\"command\",\"command\":{},\"path\":{}}}",
        json_string(command),
        json_string_path(&file)
    );
    Ok(())
}

fn image_clear_config() -> Result<()> {
    let file = image_provider_file();
    if file.exists() {
        fs::remove_file(&file)?;
    }
    println!(
        "{{\"success\":true,\"provider\":\"none\",\"path\":{}}}",
        json_string_path(&file)
    );
    Ok(())
}

fn configured_image_command() -> Option<String> {
    let contents = fs::read_to_string(image_provider_file()).ok()?;
    for line in contents.lines() {
        let (key, value) = line.split_once('=')?;
        if key == "command" {
            let decoded = env_unescape(value);
            if !decoded.trim().is_empty() {
                return Some(decoded);
            }
        }
    }
    None
}

fn reject_provider_command(command: &str) -> Result<()> {
    if command.trim().is_empty()
        || command.contains('\n')
        || command.contains('\r')
        || command.len() > 4096
    {
        return Err(CoreError::new("invalid image generation provider command").into());
    }
    Ok(())
}

fn image_generate(prompt: &str, size: &str) -> Result<()> {
    let dir = image_dir();
    fs::create_dir_all(&dir)?;
    let id = new_id("img");
    if let Some(command) = env::var("ARTIFICER_IMAGE_GENERATION_COMMAND")
        .ok()
        .filter(|value| !value.trim().is_empty())
        .or_else(configured_image_command)
    {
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

fn vision(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("status") {
        "status" => vision_status(),
        "recommendations" => vision_recommendations(),
        "configure" => {
            let provider = require_arg(args, "--provider")?;
            let command = arg_value(args, "--command").unwrap_or_default();
            vision_configure(&provider, &command)
        }
        "clear-config" => vision_clear_config(),
        other => Err(CoreError::new(format!("unsupported vision command: {other}")).into()),
    }
}

fn vision_status() -> Result<()> {
    let configured = configured_vision_provider();
    let env_provider = env::var("ARTIFICER_VISION_PROVIDER")
        .ok()
        .filter(|value| !value.trim().is_empty());
    let provider = env_provider
        .clone()
        .or_else(|| configured.as_ref().map(|item| item.0.clone()))
        .unwrap_or_else(|| "none".to_string());
    let command = env::var("ARTIFICER_VISION_COMMAND")
        .ok()
        .filter(|value| !value.trim().is_empty())
        .or_else(|| configured.as_ref().map(|item| item.1.clone()))
        .unwrap_or_default();
    println!(
        "{{\"success\":true,\"available\":{},\"provider\":{},\"command\":{},\"configured\":{},\"policy\":\"explicit-private-cost-aware-provider\",\"recommendations\":[{}]}}",
        json_bool(provider != "none"),
        json_string(&provider),
        json_string(&command),
        json_bool(configured.is_some()),
        vision_recommendations_json()
    );
    Ok(())
}

fn vision_recommendations() -> Result<()> {
    println!(
        "{{\"success\":true,\"generated_at\":\"2026-06-14\",\"policy\":\"free-software-or-non-commercial-open-source-tools-with-explicit-remote-provider-configuration\",\"providers\":[{}]}}",
        vision_recommendations_json()
    );
    Ok(())
}

fn vision_recommendations_json() -> String {
    [
        ("local-omniparser", "Local OmniParser or compatible screen parser", "local", "screenshot element grounding", "free/open model tooling; verify model license before bundling weights", "0.00", "highest privacy; best for screenshot element parsing when local GPU/CPU is acceptable"),
        ("gemini-api", "Gemini API or Vertex Gemini", "remote", "fast multimodal screenshot reasoning", "commercial API; explicit opt-in only; paid API/Cloud terms are preferable to consumer Gemini app uploads", "low", "good latency and cost for visual verification; redact screenshots and audit every upload"),
        ("openai-api", "OpenAI vision-capable API", "remote", "general screenshot reasoning", "commercial API; explicit opt-in only", "medium", "strong general vision fallback; keep provider pluggable"),
        ("anthropic-api", "Anthropic vision-capable API", "remote", "computer-use-style visual reasoning", "commercial API; explicit opt-in only", "medium", "useful comparator; keep behind the same screenshot consent policy"),
    ]
    .iter()
    .map(|(id, name, locality, use_case, license, price, note)| {
        format!(
            "{{\"id\":{},\"name\":{},\"locality\":{},\"use_case\":{},\"license\":{},\"relative_price\":{},\"note\":{}}}",
            json_string(id),
            json_string(name),
            json_string(locality),
            json_string(use_case),
            json_string(license),
            json_string(price),
            json_string(note)
        )
    })
    .collect::<Vec<_>>()
    .join(",")
}

fn vision_configure(provider: &str, command: &str) -> Result<()> {
    reject_control_value(provider, "vision provider")?;
    if !command.trim().is_empty() {
        reject_provider_command(command)?;
    }
    let file = vision_provider_file();
    if let Some(parent) = file.parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(
        &file,
        format!(
            "provider={}\ncommand={}\n",
            env_escape(provider),
            env_escape(command)
        ),
    )?;
    println!(
        "{{\"success\":true,\"provider\":{},\"command\":{},\"path\":{}}}",
        json_string(provider),
        json_string(command),
        json_string_path(&file)
    );
    Ok(())
}

fn vision_clear_config() -> Result<()> {
    let file = vision_provider_file();
    if file.exists() {
        fs::remove_file(&file)?;
    }
    println!(
        "{{\"success\":true,\"provider\":\"none\",\"path\":{}}}",
        json_string_path(&file)
    );
    Ok(())
}

fn configured_vision_provider() -> Option<(String, String)> {
    let contents = fs::read_to_string(vision_provider_file()).ok()?;
    let mut provider = String::new();
    let mut command = String::new();
    for line in contents.lines() {
        let (key, value) = line.split_once('=')?;
        match key {
            "provider" => provider = env_unescape(value),
            "command" => command = env_unescape(value),
            _ => {}
        }
    }
    if provider.trim().is_empty() {
        None
    } else {
        Some((provider, command))
    }
}

fn desktop_control(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("status") {
        "status" => desktop_control_status(),
        "configure" => {
            let command = require_arg(args, "--command")?;
            desktop_control_configure(&command)
        }
        "clear-config" => desktop_control_clear_config(),
        "snapshot" => desktop_screen_snapshot(),
        "observe" => {
            let app_name = arg_value(args, "--app");
            desktop_observe(app_name.as_deref())
        }
        "front-window-controls" => {
            let app_name = arg_value(args, "--app");
            desktop_front_window_controls(app_name.as_deref())
        }
        "focused-element" => {
            let app_name = arg_value(args, "--app");
            desktop_focused_element(app_name.as_deref())
        }
        "open-url" => {
            let url = require_arg(args, "--url")?;
            desktop_open_url(&url)
        }
        "open-app" => {
            let name = require_arg(args, "--name")?;
            desktop_open_app(&name)
        }
        "reveal-path" => {
            let path = require_arg(args, "--path")?;
            desktop_reveal_path(&path)
        }
        "type-text" => {
            let text = require_arg(args, "--text")?;
            desktop_type_text(&text)
        }
        "set-focused-value" => {
            let text = require_arg(args, "--text")?;
            let app_name = arg_value(args, "--app");
            desktop_set_focused_value(&text, app_name.as_deref())
        }
        "click" => {
            let x = require_i32_arg(args, "--x")?;
            let y = require_i32_arg(args, "--y")?;
            desktop_click(x, y)
        }
        "click-label" => {
            let label = require_arg(args, "--label")?;
            let app_name = arg_value(args, "--app");
            desktop_click_label(&label, app_name.as_deref())
        }
        "scroll" => {
            let amount = require_i32_arg(args, "--amount")?;
            desktop_scroll(amount)
        }
        "keystroke" => {
            let key = require_arg(args, "--key")?;
            desktop_keystroke(&key)
        }
        other => {
            Err(CoreError::new(format!("unsupported desktop control command: {other}")).into())
        }
    }
}

fn desktop_control_configure(command: &str) -> Result<()> {
    reject_provider_command(command)?;
    let file = desktop_control_provider_file();
    if let Some(parent) = file.parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(&file, format!("command={}\n", env_escape(command)))?;
    println!(
        "{{\"success\":true,\"provider\":\"agent-desktop\",\"command\":{},\"path\":{}}}",
        json_string(command),
        json_string_path(&file)
    );
    Ok(())
}

fn desktop_control_clear_config() -> Result<()> {
    let file = desktop_control_provider_file();
    if file.exists() {
        fs::remove_file(&file)?;
    }
    println!(
        "{{\"success\":true,\"provider\":\"none\",\"path\":{}}}",
        json_string_path(&file)
    );
    Ok(())
}

fn desktop_control_status() -> Result<()> {
    let os = env::consts::OS;
    let provider = desktop_control_provider();
    let provider_command = desktop_control_provider_command().unwrap_or_default();
    let legacy_available = legacy_desktop_control_available();
    println!(
        "{{\"success\":true,\"supported\":{},\"os\":{},\"adapter\":{},\"provider\":{},\"provider_command\":{},\"legacy_available\":{},\"actions\":[\"status\",\"observe\",\"snapshot\",\"front-window-controls\",\"focused-element\",\"open-url\",\"open-app\",\"reveal-path\",\"type-text\",\"set-focused-value\",\"click\",\"click-label\",\"scroll\",\"keystroke\"],\"write_actions\":\"structured-and-audited\",\"permission_checks\":[\"screen-recording\",\"accessibility\",\"automation\"],\"installables\":[{{\"id\":\"agent-desktop\",\"license\":\"Apache-2.0\",\"kind\":\"first-class-wizardry-installable\",\"recommended\":true}},{{\"id\":\"xa11y\",\"license\":\"MIT\",\"kind\":\"library-foundation\",\"recommended\":true}}],\"legacy_tools\":[\"osascript\",\"cliclick\",\"xdotool\",\"screencapture\",\"gnome-screenshot\",\"grim\"]}}",
        json_bool(provider != "none" || legacy_available),
        json_string(os),
        json_string(match provider.as_str() {
            "agent-desktop" => "agent-desktop-accessibility-provider",
            "legacy-native" => "legacy-native-fallback",
            _ => "none",
        }),
        json_string(&provider),
        json_string(&provider_command),
        json_bool(legacy_available)
    );
    Ok(())
}

fn desktop_observe(app_name: Option<&str>) -> Result<()> {
    if let Some(command) = desktop_control_provider_command() {
        let mut args = vec!["observe".to_string()];
        if let Some(app) = app_name {
            reject_control_value(app, "application name")?;
            args.push("--app".to_string());
            args.push(app.to_string());
        } else {
            args.push("--max-elements".to_string());
            args.push("25".to_string());
        }
        return print_provider_command_result("observe", &command, &args);
    }
    desktop_front_window_controls(app_name)
}

fn desktop_front_window_controls(app_name: Option<&str>) -> Result<()> {
    if let Some(command) = desktop_control_provider_command() {
        let mut args = vec!["observe".to_string()];
        if let Some(app) = app_name {
            reject_control_value(app, "application name")?;
            args.push("--app".to_string());
            args.push(app.to_string());
        }
        return print_provider_command_result("front-window-controls", &command, &args);
    }
    if env::consts::OS != "macos" {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string(
                "front-window-controls requires the agent-desktop provider on this platform"
            )
        );
        return Ok(());
    }
    let script = r#"
on replace_text(find_text, replace_text_value, subject_text)
  set AppleScript's text item delimiters to find_text
  set text_parts to every text item of subject_text
  set AppleScript's text item delimiters to replace_text_value
  set joined_text to text_parts as text
  set AppleScript's text item delimiters to ""
  return joined_text
end replace_text

on sanitize_text(raw_value)
  if raw_value is missing value then return ""
  set text_value to raw_value as text
  set text_value to my replace_text(return, " ", text_value)
  set text_value to my replace_text(linefeed, " ", text_value)
  set text_value to my replace_text(tab, " ", text_value)
  set text_value to my replace_text("|", "/", text_value)
  return text_value
end sanitize_text

tell application "System Events"
  set target_app to system attribute "ARTIFICER_DESKTOP_APP"
  if target_app is "" then
    set proc_ref to first process whose frontmost is true
  else
    set proc_ref to first process whose name is target_app
  end if
  tell proc_ref
    set output_lines to {}
    try
      set element_refs to entire contents of front window
    on error
      set element_refs to {}
    end try
    repeat with element_ref in element_refs
      try
        set element_role to role of element_ref
      on error
        set element_role to ""
      end try
      if element_role is in {"AXButton", "AXTextArea", "AXTextField", "AXComboBox", "AXStaticText"} then
        try
          set element_title to my sanitize_text(title of element_ref)
        on error
          set element_title to ""
        end try
        try
          set element_description to my sanitize_text(description of element_ref)
        on error
          set element_description to ""
        end try
        try
          set element_value to my sanitize_text(value of element_ref)
        on error
          set element_value to ""
        end try
        try
          set element_position to position of element_ref
        on error
          set element_position to {0, 0}
        end try
        try
          set element_size to size of element_ref
        on error
          set element_size to {0, 0}
        end try
        set end of output_lines to (element_role & "|" & element_title & "|" & element_description & "|" & element_value & "|" & (item 1 of element_position as text) & "," & (item 2 of element_position as text) & "|" & (item 1 of element_size as text) & "," & (item 2 of element_size as text))
      end if
    end repeat
  end tell
end tell
return output_lines as text
"#;
    let envs = app_name
        .map(|value| vec![("ARTIFICER_DESKTOP_APP", value)])
        .unwrap_or_default();
    let Some(output) = run_osascript_capture(script, &envs)? else {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string("front-window-controls command was unavailable or denied")
        );
        return Ok(());
    };
    let controls = output
        .lines()
        .filter_map(parse_control_line)
        .collect::<Vec<_>>();
    let controls_json = controls
        .iter()
        .map(|control| control.json())
        .collect::<Vec<_>>()
        .join(",");
    println!("{{\"success\":true,\"controls\":[{controls_json}]}}");
    Ok(())
}

fn desktop_focused_element(app_name: Option<&str>) -> Result<()> {
    if let Some(command) = desktop_control_provider_command() {
        let mut args = vec!["observe".to_string()];
        if let Some(app) = app_name {
            reject_control_value(app, "application name")?;
            args.push("--app".to_string());
            args.push(app.to_string());
        }
        args.push("--query".to_string());
        args.push(":focus".to_string());
        return print_provider_command_result("focused-element", &command, &args);
    }
    if env::consts::OS != "macos" {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string("focused-element requires the agent-desktop provider on this platform")
        );
        return Ok(());
    }
    let script = r#"
on replace_text(find_text, replace_text_value, subject_text)
  set AppleScript's text item delimiters to find_text
  set text_parts to every text item of subject_text
  set AppleScript's text item delimiters to replace_text_value
  set joined_text to text_parts as text
  set AppleScript's text item delimiters to ""
  return joined_text
end replace_text

on sanitize_text(raw_value)
  if raw_value is missing value then return ""
  set text_value to raw_value as text
  set text_value to my replace_text(return, " ", text_value)
  set text_value to my replace_text(linefeed, " ", text_value)
  set text_value to my replace_text(tab, " ", text_value)
  set text_value to my replace_text("|", "/", text_value)
  return text_value
end sanitize_text

tell application "System Events"
  set target_app to system attribute "ARTIFICER_DESKTOP_APP"
  if target_app is "" then
    set proc_ref to first process whose frontmost is true
  else
    set proc_ref to first process whose name is target_app
  end if
  tell proc_ref
    set element_ref to value of attribute "AXFocusedUIElement"
    set element_role to role of element_ref
    try
      set element_title to my sanitize_text(title of element_ref)
    on error
      set element_title to ""
    end try
    try
      set element_description to my sanitize_text(description of element_ref)
    on error
      set element_description to ""
    end try
    try
      set element_value to my sanitize_text(value of element_ref)
    on error
      set element_value to ""
    end try
    try
      set element_position to position of element_ref
    on error
      set element_position to {0, 0}
    end try
    try
      set element_size to size of element_ref
    on error
      set element_size to {0, 0}
    end try
    return element_role & "|" & element_title & "|" & element_description & "|" & element_value & "|" & (item 1 of element_position as text) & "," & (item 2 of element_position as text) & "|" & (item 1 of element_size as text) & "," & (item 2 of element_size as text)
  end tell
end tell
"#;
    let envs = app_name
        .map(|value| vec![("ARTIFICER_DESKTOP_APP", value)])
        .unwrap_or_default();
    let Some(output) = run_osascript_capture(script, &envs)? else {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string("focused-element command was unavailable or denied")
        );
        return Ok(());
    };
    let Some(control) = parse_control_line(output.trim()) else {
        println!(
            "{{\"success\":false,\"error\":{}}}",
            json_string("focused-element did not return a readable control")
        );
        return Ok(());
    };
    println!("{{\"success\":true,\"control\":{}}}", control.json());
    Ok(())
}

fn desktop_open_url(url: &str) -> Result<()> {
    let success = desktop_open_url_apply(url)?;
    record_desktop_control("open-url", &format!("url={url}"), success)?;
    print_control_result("open-url", success)
}

fn desktop_open_url_apply(url: &str) -> Result<bool> {
    reject_control_value(url, "url")?;
    let success = if env::consts::OS == "macos" {
        command_status("open", [OsStr::new(url)])?
    } else {
        command_status("xdg-open", [OsStr::new(url)])?
    };
    Ok(success)
}

fn desktop_open_app(name: &str) -> Result<()> {
    let success = desktop_open_app_apply(name)?;
    record_desktop_control("open-app", &format!("name={name}"), success)?;
    print_control_result("open-app", success)
}

fn desktop_open_app_apply(name: &str) -> Result<bool> {
    reject_control_value(name, "application name")?;
    if let Some(command) = desktop_control_provider_command() {
        return provider_status(
            &command,
            [OsStr::new("focus"), OsStr::new("--app"), OsStr::new(name)],
        );
    }
    let success = if env::consts::OS == "macos" {
        run_osascript(
            "tell application (system attribute \"ARTIFICER_DESKTOP_APP\") to activate",
            &[("ARTIFICER_DESKTOP_APP", name)],
        )?
    } else {
        desktop_open_linux_app(name)?
    };
    Ok(success)
}

fn desktop_reveal_path(path: &str) -> Result<()> {
    let success = desktop_reveal_path_apply(path)?;
    record_desktop_control("reveal-path", &format!("path={path}"), success)?;
    print_control_result("reveal-path", success)
}

fn desktop_reveal_path_apply(path: &str) -> Result<bool> {
    reject_control_value(path, "path")?;
    let success = if env::consts::OS == "macos" {
        command_status("open", [OsStr::new("-R"), OsStr::new(path)])?
    } else {
        let target = Path::new(path);
        let dir = if target.is_dir() {
            target
        } else {
            target.parent().unwrap_or_else(|| Path::new(path))
        };
        command_status("xdg-open", [dir.as_os_str()])?
    };
    Ok(success)
}

fn desktop_type_text(text: &str) -> Result<()> {
    let success = desktop_type_text_apply(text)?;
    record_desktop_control(
        "type-text",
        "text=<redacted> verification=provider-exit-only",
        success,
    )?;
    print_control_result_with_verification("type-text", success, false, "provider-exit-only", None)
}

fn desktop_type_text_apply(text: &str) -> Result<bool> {
    reject_control_value(text, "text")?;
    if let Some(command) = desktop_control_provider_command() {
        return provider_status(
            &command,
            [OsStr::new("type"), OsStr::new("--text"), OsStr::new(text)],
        );
    }
    let success = if env::consts::OS == "macos" {
        run_osascript(
            "tell application \"System Events\" to keystroke (system attribute \"ARTIFICER_DESKTOP_TEXT\")",
            &[("ARTIFICER_DESKTOP_TEXT", text)],
        )?
    } else {
        command_status(
            "xdotool",
            [
                OsStr::new("type"),
                OsStr::new("--clearmodifiers"),
                OsStr::new(text),
            ],
        )?
    };
    Ok(success)
}

fn desktop_set_focused_value(text: &str, app_name: Option<&str>) -> Result<()> {
    let result = desktop_set_focused_value_apply_with_result(text, app_name)?;
    record_desktop_control(
        "set-focused-value",
        &format!("text=<redacted> verification={}", result.verification),
        result.success,
    )?;
    print_control_result_with_verification(
        "set-focused-value",
        result.success,
        result.verified,
        &result.verification,
        result.error.as_deref(),
    )
}

fn desktop_set_focused_value_apply(text: &str, app_name: Option<&str>) -> Result<bool> {
    Ok(desktop_set_focused_value_apply_with_result(text, app_name)?.success)
}

fn desktop_set_focused_value_apply_with_result(
    text: &str,
    app_name: Option<&str>,
) -> Result<DesktopControlActionResult> {
    reject_control_value(text, "text")?;
    if let Some(command) = desktop_control_provider_command() {
        if let Some(app_name) = app_name {
            reject_control_value(app_name, "application name")?;
            let applied = provider_status(
                &command,
                [
                    OsStr::new("interact"),
                    OsStr::new("--app"),
                    OsStr::new(app_name),
                    OsStr::new("--query"),
                    OsStr::new("text_field"),
                    OsStr::new("--action"),
                    OsStr::new("set-value"),
                    OsStr::new("--value"),
                    OsStr::new(text),
                ],
            )?;
            if !applied {
                return Ok(DesktopControlActionResult::failed(
                    "provider-interact-set-value",
                    "desktop control provider set-value command failed",
                ));
            }
            let verified = provider_observe_app_text(&command, app_name, text)?;
            return if verified {
                Ok(DesktopControlActionResult::verified(
                    "provider-observe-text-field",
                ))
            } else {
                Ok(DesktopControlActionResult::failed(
                    "provider-observe-text-field",
                    "post-action verification did not observe the expected value",
                ))
            };
        }
        let success = provider_status(
            &command,
            [OsStr::new("type"), OsStr::new("--text"), OsStr::new(text)],
        )?;
        return Ok(DesktopControlActionResult::unverified(
            success,
            "provider-exit-only",
        ));
    }
    let success = if env::consts::OS == "macos" {
        let script = r#"
tell application "System Events"
  set target_app to system attribute "ARTIFICER_DESKTOP_APP"
  if target_app is "" then
    set proc_ref to first process whose frontmost is true
  else
    set proc_ref to first process whose name is target_app
  end if
  tell proc_ref
    set element_ref to value of attribute "AXFocusedUIElement"
    set value of element_ref to (system attribute "ARTIFICER_DESKTOP_TEXT")
  end tell
end tell
"#;
        let mut envs = vec![("ARTIFICER_DESKTOP_TEXT", text)];
        if let Some(app_name) = app_name {
            envs.push(("ARTIFICER_DESKTOP_APP", app_name));
        }
        run_osascript(script, &envs)?
    } else {
        false
    };
    Ok(DesktopControlActionResult::unverified(
        success,
        "legacy-native-exit-only",
    ))
}

fn desktop_click(x: i32, y: i32) -> Result<()> {
    let success = desktop_click_apply(x, y)?;
    record_desktop_control("click", &format!("x={x} y={y}"), success)?;
    print_control_result("click", success)
}

fn desktop_click_apply(x: i32, y: i32) -> Result<bool> {
    reject_coordinate(x, "x")?;
    reject_coordinate(y, "y")?;
    if let Some(command) = desktop_control_provider_command() {
        let x_value = x.to_string();
        let y_value = y.to_string();
        return provider_status(
            &command,
            [
                OsStr::new("click"),
                OsStr::new("--x"),
                OsStr::new(&x_value),
                OsStr::new("--y"),
                OsStr::new(&y_value),
            ],
        );
    }
    let success = if env::consts::OS == "macos" {
        command_status("cliclick", [OsStr::new(&format!("c:{x},{y}"))])?
    } else {
        let x_value = x.to_string();
        let y_value = y.to_string();
        command_status(
            "xdotool",
            [
                OsStr::new("mousemove"),
                OsStr::new(&x_value),
                OsStr::new(&y_value),
                OsStr::new("click"),
                OsStr::new("1"),
            ],
        )?
    };
    Ok(success)
}

fn desktop_click_label(label: &str, app_name: Option<&str>) -> Result<()> {
    let success = desktop_click_label_apply(label, app_name)?;
    record_desktop_control("click-label", &format!("label={label}"), success)?;
    print_control_result("click-label", success)
}

fn desktop_click_label_apply(label: &str, app_name: Option<&str>) -> Result<bool> {
    reject_control_value(label, "label")?;
    if let Some(command) = desktop_control_provider_command() {
        let mut args = vec![
            "click".to_string(),
            "--query".to_string(),
            desktop_label_query(label)?,
        ];
        if let Some(app_name) = app_name {
            reject_control_value(app_name, "application name")?;
            args.push("--app".to_string());
            args.push(app_name.to_string());
        }
        return provider_status_owned(&command, &args);
    }
    let success = if env::consts::OS == "macos" {
        let script = r#"
set target_label to system attribute "ARTIFICER_DESKTOP_LABEL"

on replace_text(find_text, replace_text_value, subject_text)
  set AppleScript's text item delimiters to find_text
  set text_parts to every text item of subject_text
  set AppleScript's text item delimiters to replace_text_value
  set joined_text to text_parts as text
  set AppleScript's text item delimiters to ""
  return joined_text
end replace_text

on sanitize_text(raw_value)
  if raw_value is missing value then return ""
  set text_value to raw_value as text
  set text_value to my replace_text(return, " ", text_value)
  set text_value to my replace_text(linefeed, " ", text_value)
  set text_value to my replace_text(tab, " ", text_value)
  return text_value
end sanitize_text

on press_matching(element_ref, target_label)
  tell application "System Events"
    set candidate_values to {}
    try
      set end of candidate_values to my sanitize_text(title of element_ref)
    end try
    try
      set end of candidate_values to my sanitize_text(description of element_ref)
    end try
    try
      set end of candidate_values to my sanitize_text(value of element_ref)
    end try
    repeat with candidate_value in candidate_values
      if (candidate_value as text) is target_label then
        try
          perform action "AXPress" of element_ref
          return true
        end try
      end if
    end repeat
    try
      repeat with child_ref in UI elements of element_ref
        if my press_matching(child_ref, target_label) then return true
      end repeat
    end try
  end tell
  return false
end press_matching

tell application "System Events"
  set target_app to system attribute "ARTIFICER_DESKTOP_APP"
  if target_app is "" then
    set proc_ref to first process whose frontmost is true
  else
    set proc_ref to first process whose name is target_app
  end if
  tell proc_ref
    return my press_matching(front window, target_label)
  end tell
end tell
"#;
        let mut envs = vec![("ARTIFICER_DESKTOP_LABEL", label)];
        if let Some(app_name) = app_name {
            envs.push(("ARTIFICER_DESKTOP_APP", app_name));
        }
        run_osascript(script, &envs)?
    } else {
        false
    };
    Ok(success)
}

fn desktop_scroll(amount: i32) -> Result<()> {
    let success = desktop_scroll_apply(amount)?;
    record_desktop_control("scroll", &format!("amount={amount}"), success)?;
    print_control_result("scroll", success)
}

fn desktop_scroll_apply(amount: i32) -> Result<bool> {
    if amount == 0 || amount.abs() > 50 {
        return Err(CoreError::new("invalid desktop control scroll amount").into());
    }
    if let Some(command) = desktop_control_provider_command() {
        let direction = if amount > 0 { "up" } else { "down" };
        let amount_value = amount.abs().to_string();
        return provider_status(
            &command,
            [
                OsStr::new("scroll"),
                OsStr::new("--direction"),
                OsStr::new(direction),
                OsStr::new("--amount"),
                OsStr::new(&amount_value),
            ],
        );
    }
    let success = if env::consts::OS == "macos" {
        command_status("cliclick", [OsStr::new(&format!("w:{amount}"))])?
    } else {
        let button = if amount > 0 { "4" } else { "5" };
        let mut ok = true;
        for _ in 0..amount.abs() {
            ok = command_status("xdotool", [OsStr::new("click"), OsStr::new(button)])? && ok;
        }
        ok
    };
    Ok(success)
}

fn desktop_keystroke(key: &str) -> Result<()> {
    let success = desktop_keystroke_apply(key)?;
    record_desktop_control("keystroke", &format!("key={key}"), success)?;
    print_control_result("keystroke", success)
}

fn desktop_keystroke_apply(key: &str) -> Result<bool> {
    reject_control_value(key, "key")?;
    if let Some(command) = desktop_control_provider_command() {
        return provider_status(
            &command,
            [OsStr::new("key"), OsStr::new("--name"), OsStr::new(key)],
        );
    }
    let success = if env::consts::OS == "macos" {
        run_osascript(
            "tell application \"System Events\" to key code (system attribute \"ARTIFICER_DESKTOP_KEY\")",
            &[("ARTIFICER_DESKTOP_KEY", key)],
        )?
    } else {
        command_status("xdotool", [OsStr::new("key"), OsStr::new(key)])?
    };
    Ok(success)
}

fn desktop_control_provider() -> String {
    if desktop_control_provider_command().is_some() {
        "agent-desktop".to_string()
    } else if legacy_desktop_control_available() {
        "legacy-native".to_string()
    } else {
        "none".to_string()
    }
}

fn desktop_control_provider_command() -> Option<String> {
    env::var("ARTIFICER_DESKTOP_CONTROL_COMMAND")
        .ok()
        .filter(|value| !value.trim().is_empty())
        .or_else(configured_desktop_control_command)
        .or_else(|| {
            if command_exists("agent-desktop") {
                Some("agent-desktop".to_string())
            } else {
                None
            }
        })
}

fn configured_desktop_control_command() -> Option<String> {
    let contents = fs::read_to_string(desktop_control_provider_file()).ok()?;
    for line in contents.lines() {
        let (key, value) = line.split_once('=')?;
        if key == "command" {
            let decoded = env_unescape(value);
            if !decoded.trim().is_empty() {
                return Some(decoded);
            }
        }
    }
    None
}

fn legacy_desktop_control_available() -> bool {
    if env::consts::OS == "macos" {
        command_exists("osascript") || command_exists("screencapture")
    } else {
        command_exists("xdotool") || command_exists("gnome-screenshot") || command_exists("grim")
    }
}

fn provider_status<I, S>(program: &str, args: I) -> Result<bool>
where
    I: IntoIterator<Item = S>,
    S: AsRef<OsStr>,
{
    Ok(matches!(
        command_output_timeout(program, args, desktop_provider_timeout())?,
        TimedCommandOutput::Success(_)
    ))
}

fn provider_status_owned(program: &str, args: &[String]) -> Result<bool> {
    let os_args = args.iter().map(OsStr::new).collect::<Vec<_>>();
    provider_status(program, os_args)
}

fn provider_observe_app_text(program: &str, app_name: &str, expected_text: &str) -> Result<bool> {
    let escaped_text = xml_escape(expected_text);
    match command_output_timeout(
        program,
        [
            OsStr::new("observe"),
            OsStr::new("--app"),
            OsStr::new(app_name),
            OsStr::new("--query"),
            OsStr::new("text_field"),
        ],
        desktop_provider_timeout(),
    )? {
        TimedCommandOutput::Success(output) => {
            Ok(output.contains(expected_text) || output.contains(&escaped_text))
        }
        TimedCommandOutput::Failed | TimedCommandOutput::TimedOut => Ok(false),
    }
}

fn print_provider_command_result(action: &str, program: &str, args: &[String]) -> Result<()> {
    let os_args = args.iter().map(OsStr::new).collect::<Vec<_>>();
    match command_output_timeout(program, os_args, desktop_provider_timeout())? {
        TimedCommandOutput::Success(output) => {
            println!(
                "{{\"success\":true,\"action\":{},\"provider\":\"agent-desktop\",\"output\":{}}}",
                json_string(action),
                json_string(output.trim())
            );
        }
        TimedCommandOutput::TimedOut => {
            println!(
                "{{\"success\":false,\"action\":{},\"provider\":\"agent-desktop\",\"error\":\"desktop control provider timed out\"}}",
                json_string(action)
            );
        }
        TimedCommandOutput::Failed => {
            println!(
                "{{\"success\":false,\"action\":{},\"provider\":\"agent-desktop\",\"error\":\"desktop control provider command failed\"}}",
                json_string(action)
            );
        }
    }
    Ok(())
}

fn desktop_provider_timeout() -> Duration {
    let seconds = env::var("ARTIFICER_DESKTOP_CONTROL_PROVIDER_TIMEOUT_SEC")
        .ok()
        .and_then(|value| value.parse::<u64>().ok())
        .unwrap_or(8)
        .clamp(1, 60);
    Duration::from_secs(seconds)
}

fn desktop_label_query(label: &str) -> Result<String> {
    if label.contains('"') || label.contains('\\') || label.contains(']') {
        return Err(CoreError::new("invalid desktop control label selector").into());
    }
    Ok(format!("[name=\"{label}\"]"))
}

fn desktop_open_linux_app(name: &str) -> Result<bool> {
    if !linux_desktop_app_id_safe(name) {
        return Err(CoreError::new(
            "Linux desktop app launch requires a safe .desktop id or the agent-desktop provider",
        )
        .into());
    }
    if command_exists("gtk-launch") {
        return command_status("gtk-launch", [OsStr::new(name)]);
    }
    if command_exists("gio") {
        let desktop_id = if name.ends_with(".desktop") {
            name.to_string()
        } else {
            format!("{name}.desktop")
        };
        return command_status("gio", [OsStr::new("launch"), OsStr::new(&desktop_id)]);
    }
    Ok(false)
}

fn linux_desktop_app_id_safe(value: &str) -> bool {
    !value.trim().is_empty()
        && value.len() <= 256
        && value
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || matches!(ch, '.' | '-' | '_'))
}

fn run_osascript(script: &str, envs: &[(&str, &str)]) -> Result<bool> {
    Ok(run_osascript_capture(script, envs)?.is_some())
}

fn run_osascript_capture(script: &str, envs: &[(&str, &str)]) -> Result<Option<String>> {
    let mut command = Command::new("osascript");
    command
        .arg("-")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped());
    for (key, value) in envs {
        command.env(key, value);
    }
    match command.spawn() {
        Ok(mut child) => {
            if let Some(stdin) = child.stdin.as_mut() {
                stdin.write_all(script.as_bytes())?;
            }
            let output = child.wait_with_output()?;
            if output.status.success() {
                Ok(Some(
                    String::from_utf8_lossy(&output.stdout).trim().to_string(),
                ))
            } else {
                Ok(None)
            }
        }
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(None),
        Err(error) => Err(error.into()),
    }
}

enum TimedCommandOutput {
    Success(String),
    Failed,
    TimedOut,
}

fn command_output_timeout<I, S>(
    program: &str,
    args: I,
    timeout: Duration,
) -> Result<TimedCommandOutput>
where
    I: IntoIterator<Item = S>,
    S: AsRef<OsStr>,
{
    let mut child = match Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
    {
        Ok(child) => child,
        Err(error) if error.kind() == io::ErrorKind::NotFound => {
            return Ok(TimedCommandOutput::Failed);
        }
        Err(error) => return Err(error.into()),
    };
    let deadline = SystemTime::now() + timeout;
    loop {
        if child.try_wait()?.is_some() {
            let output = child.wait_with_output()?;
            return if output.status.success() {
                Ok(TimedCommandOutput::Success(
                    String::from_utf8_lossy(&output.stdout).trim().to_string(),
                ))
            } else {
                Ok(TimedCommandOutput::Failed)
            };
        }
        if SystemTime::now() >= deadline {
            let _ = child.kill();
            let _ = child.wait_with_output();
            return Ok(TimedCommandOutput::TimedOut);
        }
        std::thread::sleep(Duration::from_millis(25));
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct DesktopControlRecord {
    role: String,
    title: String,
    description: String,
    value: String,
    x: i32,
    y: i32,
    width: i32,
    height: i32,
}

impl DesktopControlRecord {
    fn json(&self) -> String {
        format!(
            "{{\"role\":{},\"title\":{},\"description\":{},\"value\":{},\"x\":{},\"y\":{},\"width\":{},\"height\":{}}}",
            json_string(&self.role),
            json_string(&self.title),
            json_string(&self.description),
            json_string(&self.value),
            self.x,
            self.y,
            self.width,
            self.height
        )
    }
}

fn parse_control_line(line: &str) -> Option<DesktopControlRecord> {
    let mut parts = line.split('|');
    let role = parts.next()?.to_string();
    let title = parts.next()?.to_string();
    let description = parts.next()?.to_string();
    let value = parts.next()?.to_string();
    let (x, y) = parse_pair(parts.next()?)?;
    let (width, height) = parse_pair(parts.next()?)?;
    Some(DesktopControlRecord {
        role,
        title,
        description,
        value,
        x,
        y,
        width,
        height,
    })
}

fn parse_pair(value: &str) -> Option<(i32, i32)> {
    let (left, right) = value.split_once(',')?;
    Some((left.trim().parse().ok()?, right.trim().parse().ok()?))
}

fn print_control_result(action: &str, success: bool) -> Result<()> {
    println!(
        "{{\"success\":{},\"action\":{}}}",
        if success { "true" } else { "false" },
        json_string(action)
    );
    Ok(())
}

struct DesktopControlActionResult {
    success: bool,
    verified: bool,
    verification: String,
    error: Option<String>,
}

impl DesktopControlActionResult {
    fn verified(verification: &str) -> Self {
        Self {
            success: true,
            verified: true,
            verification: verification.to_string(),
            error: None,
        }
    }

    fn unverified(success: bool, verification: &str) -> Self {
        Self {
            success,
            verified: false,
            verification: verification.to_string(),
            error: None,
        }
    }

    fn failed(verification: &str, error: &str) -> Self {
        Self {
            success: false,
            verified: false,
            verification: verification.to_string(),
            error: Some(error.to_string()),
        }
    }
}

fn print_control_result_with_verification(
    action: &str,
    success: bool,
    verified: bool,
    verification: &str,
    error: Option<&str>,
) -> Result<()> {
    if let Some(error) = error {
        println!(
            "{{\"success\":{},\"action\":{},\"verified\":{},\"verification\":{},\"error\":{}}}",
            json_bool(success),
            json_string(action),
            json_bool(verified),
            json_string(verification),
            json_string(error)
        );
    } else {
        println!(
            "{{\"success\":{},\"action\":{},\"verified\":{},\"verification\":{}}}",
            json_bool(success),
            json_string(action),
            json_bool(verified),
            json_string(verification)
        );
    }
    Ok(())
}

fn record_desktop_control(action: &str, detail: &str, success: bool) -> Result<()> {
    append_jsonl(
        &state_root().join("desktop-control.jsonl"),
        &format!(
            "{{\"id\":{},\"kind\":\"desktop-control\",\"action\":{},\"detail\":{},\"success\":{},\"created_at\":{}}}",
            json_string(&new_id("desktop")),
            json_string(action),
            json_string(detail),
            if success { "true" } else { "false" },
            json_string(&timestamp_string())
        ),
    )
}

fn reject_control_value(value: &str, label: &str) -> Result<()> {
    if value.trim().is_empty() || value.contains('\n') || value.contains('\r') || value.len() > 4096
    {
        return Err(CoreError::new(format!("invalid desktop control {label}")).into());
    }
    Ok(())
}

fn reject_coordinate(value: i32, label: &str) -> Result<()> {
    if !(0..=20000).contains(&value) {
        return Err(CoreError::new(format!("invalid desktop control {label} coordinate")).into());
    }
    Ok(())
}

fn desktop_screen_snapshot() -> Result<()> {
    match desktop_snapshot_file()? {
        Some((output, method)) => {
            println!(
                "{{\"success\":true,\"path\":{},\"method\":{}}}",
                json_string_path(&output),
                json_string(method)
            );
        }
        None => {
            println!(
                "{{\"success\":false,\"error\":\"desktop snapshot command was unavailable or denied\",\"attempted\":\"screencapture,gnome-screenshot,grim\"}}"
            );
        }
    }
    Ok(())
}

fn desktop_snapshot_file() -> Result<Option<(PathBuf, &'static str)>> {
    let dir = state_root().join("desktop-snapshots");
    fs::create_dir_all(&dir)?;
    let output = dir.join(format!("{}.png", new_id("screen")));
    if let Some(command) = desktop_control_provider_command() {
        let args = [
            OsStr::new("screenshot"),
            OsStr::new("--output"),
            output.as_os_str(),
        ];
        if matches!(
            command_output_timeout(&command, args, desktop_provider_timeout())?,
            TimedCommandOutput::Success(_)
        ) && output.is_file()
        {
            return Ok(Some((output, "agent-desktop")));
        }
    }
    if env::consts::OS == "macos" {
        if command_status("screencapture", ["-x".as_ref(), output.as_os_str()])? && output.is_file()
        {
            return Ok(Some((output, "screencapture")));
        }
    } else {
        if command_status("gnome-screenshot", ["-f".as_ref(), output.as_os_str()])?
            && output.is_file()
        {
            return Ok(Some((output, "gnome-screenshot")));
        }
        if command_status("grim", [output.as_os_str()])? && output.is_file() {
            return Ok(Some((output, "grim")));
        }
    }
    Ok(None)
}

fn background_agents(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str).unwrap_or("state") {
        "state" => background_agents_state(),
        "list" => background_agents_list(),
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
    let agents = active_agent_records();
    let enabled = agents.iter().filter(|agent| agent.enabled).count();
    println!(
        "{{\"success\":true,\"path\":{},\"events\":{},\"agents\":{},\"enabled_agents\":{},\"worker_model\":\"resident-agents-with-durable-event-log\",\"tick_action\":\"background-agents tick\"}}",
        json_string_path(&file),
        count_lines(&file),
        agents.len(),
        enabled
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
    let agents = active_agent_records();
    let enabled_agents = agents
        .iter()
        .filter(|agent| agent.enabled)
        .map(|agent| agent.to_json())
        .collect::<Vec<_>>();
    let events = count_lines(&agents_file());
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
        "{{\"success\":true,\"tick_id\":{},\"checked_events\":{},\"processed\":{},\"message\":\"Resident worker tick completed.\",\"enabled_agents\":[{}]}}",
        json_string(&tick_id),
        events,
        enabled_agents.len(),
        enabled_agents.join(",")
    );
    Ok(())
}

fn background_agents_list() -> Result<()> {
    let agents = active_agent_records()
        .into_iter()
        .map(|agent| agent.to_json())
        .collect::<Vec<_>>();
    print_json_line_array("agents", &agents)
}

#[derive(Clone, Debug, Eq, PartialEq)]
struct AgentRecord {
    id: String,
    enabled: bool,
    mandate: String,
    updated_at: String,
}

impl AgentRecord {
    fn from_json_line(line: &str) -> Option<Self> {
        if json_field(line, "kind").as_deref() != Some("resident-agent") {
            return None;
        }
        Some(Self {
            id: json_field(line, "id")?,
            enabled: json_bool_field(line, "enabled"),
            mandate: json_field(line, "mandate").unwrap_or_default(),
            updated_at: json_field(line, "updated_at").unwrap_or_default(),
        })
    }

    fn to_json(&self) -> String {
        format!(
            "{{\"id\":{},\"kind\":\"resident-agent\",\"enabled\":{},\"mandate\":{},\"updated_at\":{}}}",
            json_string(&self.id),
            if self.enabled { "true" } else { "false" },
            json_string(&self.mandate),
            json_string(&self.updated_at)
        )
    }
}

fn active_agent_records() -> Vec<AgentRecord> {
    let mut by_id = HashMap::<String, AgentRecord>::new();
    if let Ok(contents) = fs::read_to_string(agents_file()) {
        for record in contents.lines().filter_map(AgentRecord::from_json_line) {
            by_id.insert(record.id.clone(), record);
        }
    }
    let mut records = by_id.into_values().collect::<Vec<_>>();
    records.sort_by(|left, right| left.id.cmp(&right.id));
    records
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

fn app_state_root() -> PathBuf {
    if let Ok(value) = env::var("ARTIFICER_DATA_ROOT") {
        return PathBuf::from(value);
    }
    if let Ok(value) = env::var("ARTIFICER_STATE_ROOT") {
        return PathBuf::from(value);
    }
    if let Ok(value) = env::var("XDG_STATE_HOME") {
        return PathBuf::from(value).join("artificer");
    }
    home_dir().join(".local/state/artificer")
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

fn experimental_features_file() -> PathBuf {
    config_root().join("experimental-features.env")
}

fn desktop_pilot_file() -> PathBuf {
    state_root().join("desktop-pilot.jsonl")
}

fn verification_file() -> PathBuf {
    state_root().join("verification.jsonl")
}

fn cognitive_workspace_file() -> PathBuf {
    state_root().join("cognitive-workspace.jsonl")
}

fn reasoning_policy_file() -> PathBuf {
    config_root().join("reasoning-policy.env")
}

fn memory_evolution_file() -> PathBuf {
    state_root().join("memory-evolution.jsonl")
}

fn knowledge_ingest_file() -> PathBuf {
    state_root().join("knowledge-ingest.jsonl")
}

fn formal_check_file() -> PathBuf {
    state_root().join("formal-check.jsonl")
}

fn run_interpretability_file() -> PathBuf {
    state_root().join("run-interpretability.jsonl")
}

fn harness_evolution_file() -> PathBuf {
    state_root().join("harness-evolution.jsonl")
}

fn model_faculty_file() -> PathBuf {
    state_root().join("model-faculties.jsonl")
}

fn artifact_regenerator_file() -> PathBuf {
    state_root().join("artifact-regenerator.jsonl")
}

fn capability_events_file() -> PathBuf {
    state_root().join("capability-events.jsonl")
}

fn image_dir() -> PathBuf {
    state_root().join("artifacts/images")
}

fn image_provider_file() -> PathBuf {
    config_root().join("image-provider.env")
}

fn vision_provider_file() -> PathBuf {
    config_root().join("vision-provider.env")
}

fn desktop_control_provider_file() -> PathBuf {
    config_root().join("desktop-control-provider.env")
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

fn record_capability_event(action: &str, feature: &str, detail: &str, success: bool) -> Result<()> {
    append_jsonl(
        &capability_events_file(),
        &format!(
            "{{\"id\":{},\"kind\":\"capability-event\",\"action\":{},\"feature\":{},\"detail\":{},\"success\":{},\"created_at\":{}}}",
            json_string(&new_id("cap")),
            json_string(action),
            json_string(feature),
            json_string(detail),
            json_bool(success),
            json_string(&timestamp_string())
        ),
    )
}

fn recent_image_artifacts(limit: usize) -> Vec<String> {
    fs::read_to_string(artifact_index_file())
        .map(|contents| {
            contents
                .lines()
                .rev()
                .filter(|line| {
                    json_field(line, "kind")
                        .map(|kind| kind == "image")
                        .unwrap_or(false)
                })
                .take(limit)
                .map(|line| {
                    let id = json_field(line, "id").unwrap_or_else(|| "unknown".to_string());
                    let provider =
                        json_field(line, "provider").unwrap_or_else(|| "unknown".to_string());
                    let prompt = json_field(line, "prompt").unwrap_or_default();
                    let path = json_field(line, "path").unwrap_or_default();
                    format!("{id} via {provider}: {prompt} ({path})")
                })
                .collect()
        })
        .unwrap_or_default()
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

fn require_i32_arg(args: &[String], key: &str) -> Result<i32> {
    let value = require_arg(args, key)?;
    value
        .parse()
        .map_err(|_| CoreError::new(format!("invalid integer argument {key}")).into())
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

fn env_escape(value: &str) -> String {
    value
        .replace('\\', "\\\\")
        .replace('\n', "\\n")
        .replace('\r', "\\r")
}

fn env_unescape(value: &str) -> String {
    let mut output = String::new();
    let mut escaped = false;
    for ch in value.chars() {
        if escaped {
            match ch {
                'n' => output.push('\n'),
                'r' => output.push('\r'),
                '\\' => output.push('\\'),
                other => {
                    output.push('\\');
                    output.push(other);
                }
            }
            escaped = false;
        } else if ch == '\\' {
            escaped = true;
        } else {
            output.push(ch);
        }
    }
    if escaped {
        output.push('\\');
    }
    output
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

fn read_trimmed_file(path: &Path) -> Option<String> {
    fs::read_to_string(path)
        .ok()
        .map(|text| text.trim().to_string())
}

fn read_i64_file(path: &Path, default: i64) -> i64 {
    read_trimmed_file(path)
        .and_then(|value| value.parse::<i64>().ok())
        .unwrap_or(default)
}

fn file_size(path: &Path) -> u64 {
    fs::metadata(path).map(|meta| meta.len()).unwrap_or(0)
}

fn json_field(line: &str, key: &str) -> Option<String> {
    let needle = format!("\"{key}\":");
    let start = line.find(&needle)? + needle.len();
    let rest = line[start..].trim_start();
    let mut chars = rest.chars();
    if chars.next()? != '"' {
        return None;
    }
    let mut value = String::new();
    let mut escaped = false;
    for ch in chars {
        if escaped {
            match ch {
                '"' => value.push('"'),
                '\\' => value.push('\\'),
                '/' => value.push('/'),
                'n' => value.push('\n'),
                'r' => value.push('\r'),
                't' => value.push('\t'),
                other => value.push(other),
            }
            escaped = false;
        } else if ch == '\\' {
            escaped = true;
        } else if ch == '"' {
            return Some(value);
        } else {
            value.push(ch);
        }
    }
    None
}

fn json_bool_field(line: &str, key: &str) -> bool {
    let needle = format!("\"{key}\":");
    let Some(start) = line.find(&needle).map(|index| index + needle.len()) else {
        return false;
    };
    line[start..].trim_start().starts_with("true")
}

fn json_bool(value: bool) -> &'static str {
    if value {
        "true"
    } else {
        "false"
    }
}

fn readiness_status(ready: bool) -> String {
    if ready {
        "available"
    } else {
        "runtime-missing"
    }
    .to_string()
}

fn readiness_health(ready: bool) -> String {
    if ready { "ready" } else { "missing" }.to_string()
}

fn repo_file_exists(relative_path: &str) -> bool {
    repo_root_candidates()
        .into_iter()
        .any(|root| root.join(relative_path).is_file())
}

fn repo_root_candidates() -> Vec<PathBuf> {
    let mut roots = Vec::new();
    if let Ok(root) = env::var("ARTIFICER_CORE_ROOT") {
        if !root.trim().is_empty() {
            roots.push(PathBuf::from(root));
        }
    }
    if let Ok(root) = env::var("ARTIFICER_REPO_ROOT") {
        if !root.trim().is_empty() {
            roots.push(PathBuf::from(root));
        }
    }
    if let Ok(cwd) = env::current_dir() {
        roots.push(cwd);
    }
    if let Ok(exe) = env::current_exe() {
        let mut current = exe.as_path();
        while let Some(parent) = current.parent() {
            roots.push(parent.to_path_buf());
            current = parent;
        }
    }
    roots
}

fn command_exists(command_name: &str) -> bool {
    if command_name.contains(std::path::MAIN_SEPARATOR) {
        return Path::new(command_name).is_file();
    }
    let Some(paths) = env::var_os("PATH") else {
        return false;
    };
    env::split_paths(&paths).any(|path| path.join(command_name).is_file())
}

fn governed_kernel_available() -> bool {
    if command_exists("governed-work-kernel") {
        return true;
    }
    let home = home_dir();
    home.join(".cargo/bin/governed-work-kernel").is_file()
        || home.join(".local/bin/governed-work-kernel").is_file()
}

fn image_generation_status() -> String {
    if env::var("ARTIFICER_IMAGE_GENERATION_FAKE").ok().as_deref() == Some("1") {
        return "available-fake-provider".to_string();
    }
    if configured_image_command().is_some() {
        "available".to_string()
    } else {
        "configured-or-adapter-required".to_string()
    }
}

fn image_generation_health() -> String {
    if env::var("ARTIFICER_IMAGE_GENERATION_FAKE").ok().as_deref() == Some("1") {
        return "ready".to_string();
    }
    if configured_image_command().is_some() {
        "ready".to_string()
    } else {
        "provider-required".to_string()
    }
}

fn vision_status_label() -> String {
    if configured_vision_provider().is_some()
        || env::var("ARTIFICER_VISION_PROVIDER")
            .ok()
            .filter(|value| !value.trim().is_empty())
            .is_some()
    {
        "available".to_string()
    } else {
        "provider-required".to_string()
    }
}

fn vision_health() -> String {
    if configured_vision_provider().is_some()
        || env::var("ARTIFICER_VISION_PROVIDER")
            .ok()
            .filter(|value| !value.trim().is_empty())
            .is_some()
    {
        "ready".to_string()
    } else {
        "provider-required".to_string()
    }
}

fn desktop_control_status_label() -> String {
    match desktop_control_provider().as_str() {
        "agent-desktop" => "available".to_string(),
        "legacy-native" => "legacy-fallback".to_string(),
        _ => "provider-required".to_string(),
    }
}

fn desktop_control_health() -> String {
    match desktop_control_provider().as_str() {
        "agent-desktop" => "ready".to_string(),
        "legacy-native" => "legacy-fallback".to_string(),
        _ => "provider-required".to_string(),
    }
}

fn voice_recognition_root() -> PathBuf {
    if let Ok(root) = env::var("VOICE_RECOGNITION_ROOT_DIR") {
        if !root.trim().is_empty() {
            return PathBuf::from(root);
        }
    }
    if let Ok(root) = env::var("WIZARDRY_VOICE_RECOGNITION_DIR") {
        if !root.trim().is_empty() {
            return PathBuf::from(root);
        }
    }
    let state_home = env::var("XDG_STATE_HOME")
        .map(PathBuf::from)
        .ok()
        .or_else(|| Some(home_dir().join(".local/state")))
        .unwrap_or_else(|| PathBuf::from("."));
    state_home.join("wizardry/voice-recognition")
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

    #[test]
    fn reads_flat_json_fields_used_by_jsonl_records() {
        let line =
            "{\"id\":\"mem-1\",\"kind\":\"memory\",\"enabled\":true,\"text\":\"a\\\"b\\\\c\\n\"}";
        assert_eq!(json_field(line, "id").as_deref(), Some("mem-1"));
        assert_eq!(json_field(line, "kind").as_deref(), Some("memory"));
        assert_eq!(json_field(line, "text").as_deref(), Some("a\"b\\c\n"));
        assert!(json_bool_field(line, "enabled"));
    }
}

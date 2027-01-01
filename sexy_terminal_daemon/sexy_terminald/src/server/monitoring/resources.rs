use std::time::{SystemTime, UNIX_EPOCH};
use sysinfo::{CpuRefreshKind, ProcessRefreshKind, ProcessesToUpdate, System};

use super::rpc;

const PROCESS_LIMIT: usize = 512;

pub(super) trait ResourceSampler: Send + 'static {
    fn sample(&mut self) -> Option<rpc::SystemSnapshot>;
    fn hardware_info() -> rpc::HardwareInfo;
}

#[derive(Default)]
pub(super) struct SysinfoSampler {
    system: System,
    warmed_up: bool,
}

impl ResourceSampler for SysinfoSampler {
    fn sample(&mut self) -> Option<rpc::SystemSnapshot> {
        refresh(&mut self.system);
        let snapshot = self.warmed_up.then(|| snapshot(&self.system));
        self.warmed_up = true;
        snapshot
    }

    fn hardware_info() -> rpc::HardwareInfo {
        hardware_info()
    }
}

fn refresh(system: &mut System) {
    system.refresh_cpu_usage();
    system.refresh_memory();
    system.refresh_processes_specifics(
        ProcessesToUpdate::All,
        true,
        ProcessRefreshKind::nothing().with_cpu().with_memory(),
    );
}

// Translate host library types at this boundary. The API uses only portable units and fields.
fn snapshot(system: &System) -> rpc::SystemSnapshot {
    let mut processes: Vec<_> = system.processes().values().collect();
    let process_count = processes.len();
    processes.sort_unstable_by(|a, b| {
        b.cpu_usage()
            .total_cmp(&a.cpu_usage())
            .then_with(|| b.memory().cmp(&a.memory()))
            .then_with(|| a.pid().cmp(&b.pid()))
    });
    rpc::SystemSnapshot {
        sampled_at_unix_ms: SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map_or(0, |duration| duration.as_millis() as u64),
        cpu: Some(rpc::CpuMetrics {
            usage_percent: system.global_cpu_usage(),
            logical_cpu_usage_percent: system.cpus().iter().map(|cpu| cpu.cpu_usage()).collect(),
        }),
        memory: Some(rpc::MemoryMetrics {
            total_bytes: system.total_memory(),
            available_bytes: system.available_memory(),
            used_bytes: system.used_memory(),
            swap_total_bytes: system.total_swap(),
            swap_used_bytes: system.used_swap(),
        }),
        processes: processes
            .into_iter()
            .take(PROCESS_LIMIT)
            .map(|process| rpc::ProcessMetrics {
                pid: process.pid().as_u32(),
                parent_pid: process.parent().map(|pid| pid.as_u32()),
                name: process.name().to_string_lossy().chars().take(256).collect(),
                cpu_usage_percent: process.cpu_usage(),
                resident_memory_bytes: process.memory(),
                started_at_unix_seconds: process.start_time(),
            })
            .collect(),
        process_count: process_count as u64,
        processes_truncated: process_count > PROCESS_LIMIT,
        gpus: None,
        gpu_diagnostic: None,
    }
}

fn hardware_info() -> rpc::HardwareInfo {
    let mut system = System::new();
    system.refresh_cpu_list(CpuRefreshKind::nothing());
    system.refresh_memory();
    rpc::HardwareInfo {
        logical_cpus: system
            .cpus()
            .iter()
            .enumerate()
            .map(|(index, cpu)| rpc::LogicalCpuInfo {
                index: index as u32,
                label: reported(cpu.name()),
                vendor: reported(cpu.vendor_id()),
                model: reported(cpu.brand()),
            })
            .collect(),
        physical_core_count: System::physical_core_count().and_then(|count| count.try_into().ok()),
        total_memory_bytes: Some(system.total_memory()).filter(|bytes| *bytes != 0),
        gpus: None,
        memory_modules: None,
    }
}

fn reported(value: &str) -> Option<String> {
    let value = value.trim();
    (!value.is_empty()).then(|| value.to_owned())
}

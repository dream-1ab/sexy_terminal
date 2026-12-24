use std::{
    pin::Pin,
    sync::Arc,
    time::{Duration, SystemTime, UNIX_EPOCH},
};

use sysinfo::{CpuRefreshKind, ProcessRefreshKind, ProcessesToUpdate, System};
use tokio::sync::watch;
use tokio_stream::{Stream, StreamExt, wrappers::WatchStream};
use tonic::{Request, Response, Status};

mod gpu;

use crate::monitoring_rpc as rpc;

use rpc::system_monitor_server::{SystemMonitor, SystemMonitorServer};

const SAMPLE_INTERVAL: Duration = Duration::from_secs(1);
const PROCESS_LIMIT: usize = 512;

type Latest = Option<Arc<rpc::SystemSnapshot>>;

pub(super) struct Monitor {
    latest: watch::Receiver<Latest>,
}

pub(super) fn service(stop: watch::Receiver<bool>) -> SystemMonitorServer<Monitor> {
    let (sender, latest) = watch::channel(None);
    tokio::spawn(sample(sender, stop));
    SystemMonitorServer::new(Monitor { latest })
}

async fn sample(sender: watch::Sender<Latest>, mut stop: watch::Receiver<bool>) {
    let mut system = System::new();
    let mut ticks = tokio::time::interval(SAMPLE_INTERVAL);
    ticks.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
    let mut warmed_up = false;
    let mut last_gpu_diagnostic = None;
    loop {
        tokio::select! {
            biased;
            _ = stop.wait_for(|stopping| *stopping) => break,
            _ = ticks.tick() => {}
        }
        let result = tokio::task::spawn_blocking(move || {
            refresh(&mut system);
            let snapshot = warmed_up.then(|| snapshot(&system));
            (system, snapshot)
        })
        .await;
        let Ok((refreshed, value)) = result else {
            eprintln!("System monitoring sampler stopped");
            break;
        };
        system = refreshed;
        warmed_up = true;
        if let Some(mut value) = value {
            match gpu::metrics().await {
                Ok(metrics) => value.gpus = Some(metrics),
                Err(diagnostic) => value.gpu_diagnostic = Some(diagnostic),
            }
            if value.gpu_diagnostic != last_gpu_diagnostic {
                if let Some(diagnostic) = &value.gpu_diagnostic {
                    eprintln!("GPU monitoring: {}", diagnostic.detail);
                } else {
                    eprintln!("GPU monitoring recovered");
                }
                last_gpu_diagnostic = value.gpu_diagnostic.clone();
            }
            sender.send_replace(Some(Arc::new(value)));
        }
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

fn for_client(value: &rpc::SystemSnapshot, include_processes: bool) -> rpc::SystemSnapshot {
    rpc::SystemSnapshot {
        sampled_at_unix_ms: value.sampled_at_unix_ms,
        cpu: value.cpu.clone(),
        memory: value.memory,
        processes: if include_processes {
            value.processes.clone()
        } else {
            Vec::new()
        },
        process_count: value.process_count,
        processes_truncated: include_processes && value.processes_truncated,
        gpus: value.gpus.clone(),
        gpu_diagnostic: value.gpu_diagnostic.clone(),
    }
}

#[tonic::async_trait]
impl SystemMonitor for Monitor {
    type WatchStream = Pin<Box<dyn Stream<Item = Result<rpc::SystemSnapshot, Status>> + Send>>;

    async fn get_hardware_info(
        &self,
        _: Request<rpc::HardwareInfoRequest>,
    ) -> Result<Response<rpc::HardwareInfo>, Status> {
        let mut info = tokio::task::spawn_blocking(hardware_info)
            .await
            .map_err(|_| Status::internal("Hardware inventory collection failed"))?;
        info.gpus = gpu::inventory().await;
        Ok(Response::new(info))
    }

    async fn get_snapshot(
        &self,
        request: Request<rpc::MonitorRequest>,
    ) -> Result<Response<rpc::SystemSnapshot>, Status> {
        let mut latest = self.latest.clone();
        let reading = latest
            .wait_for(Option::is_some)
            .await
            .map_err(|_| Status::unavailable("System monitoring stopped"))?;
        Ok(Response::new(for_client(
            reading.as_ref().unwrap(),
            request.into_inner().include_processes,
        )))
    }

    async fn watch(
        &self,
        request: Request<rpc::MonitorRequest>,
    ) -> Result<Response<Self::WatchStream>, Status> {
        let include_processes = request.into_inner().include_processes;
        let stream = WatchStream::new(self.latest.clone()).filter_map(move |value| {
            value.map(|reading| Ok(for_client(&reading, include_processes)))
        });
        Ok(Response::new(Box::pin(stream)))
    }
}

#[cfg(all(test, any(target_os = "macos", target_os = "linux")))]
mod tests {
    use super::*;

    #[tokio::test]
    async fn monitoring_rpc_streams_portable_host_metrics() {
        tokio::time::timeout(Duration::from_secs(8), async {
            let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
            let address = listener.local_addr().unwrap();
            let (stop, signal) = watch::channel(false);
            let mut shutdown = signal.clone();
            let server = tokio::spawn(
                tonic::transport::Server::builder()
                    .add_service(service(signal))
                    .serve_with_incoming_shutdown(
                        tokio_stream::wrappers::TcpListenerStream::new(listener),
                        async move {
                            let _ = shutdown.wait_for(|value| *value).await;
                        },
                    ),
            );
            let mut client = rpc::system_monitor_client::SystemMonitorClient::connect(format!(
                "http://{address}"
            ))
            .await
            .unwrap();
            let hardware = client
                .get_hardware_info(rpc::HardwareInfoRequest {})
                .await
                .unwrap()
                .into_inner();
            assert!(!hardware.logical_cpus.is_empty());
            assert_eq!(hardware.logical_cpus[0].index, 0);
            assert!(hardware.total_memory_bytes.unwrap() > 0);
            let summary = client
                .get_snapshot(rpc::MonitorRequest {
                    include_processes: false,
                })
                .await
                .unwrap()
                .into_inner();
            assert!(summary.memory.unwrap().total_bytes > 0);
            assert!(!summary.cpu.unwrap().logical_cpu_usage_percent.is_empty());
            assert!(summary.processes.is_empty());
            assert!(summary.process_count > 0);
            let mut readings = client
                .watch(rpc::MonitorRequest {
                    include_processes: true,
                })
                .await
                .unwrap()
                .into_inner();
            let first = readings.message().await.unwrap().unwrap();
            let second = readings.message().await.unwrap().unwrap();
            assert!(!first.processes.is_empty());
            assert!(second.sampled_at_unix_ms > first.sampled_at_unix_ms);
            stop.send_replace(true);
            drop(readings);
            drop(client);
            server.await.unwrap().unwrap();
        })
        .await
        .expect("Monitoring RPC timed out");
    }
}

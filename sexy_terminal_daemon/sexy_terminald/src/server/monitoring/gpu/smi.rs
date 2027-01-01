use std::{
    io,
    process::Output,
    time::{Duration, Instant},
};

use tokio::{process::Command, sync::Mutex};

use super::rpc::{self, gpu_diagnostic::Reason};

type Reading = Result<rpc::GpuMetrics, rpc::GpuDiagnostic>;
const QUERY_TIMEOUT: Duration = Duration::from_secs(2);

struct CachedReading {
    expires: Instant,
    metrics: Reading,
}

pub(super) async fn metrics() -> Reading {
    static CACHE: Mutex<Option<CachedReading>> = Mutex::const_new(None);
    let mut cache = CACHE.lock().await;
    if let Some(reading) = cache
        .as_ref()
        .filter(|reading| reading.expires > Instant::now())
    {
        return reading.metrics.clone();
    }
    let metrics = query().await;
    let delay = if metrics.is_ok() {
        Duration::from_millis(500)
    } else {
        Duration::from_secs(10)
    };
    *cache = Some(CachedReading {
        expires: Instant::now() + delay,
        metrics: metrics.clone(),
    });
    metrics
}

async fn query() -> Reading {
    let executable = "nvidia-smi";
    let output = run(executable).await;
    #[cfg(target_os = "linux")]
    let (executable, output) = {
        if matches!(&output, Ok(Err(error)) if error.kind() == io::ErrorKind::NotFound)
            && let Some(wsl_smi) = crate::platform::linux::wsl_nvidia_smi()
        {
            (wsl_smi, run(wsl_smi).await)
        } else {
            (executable, output)
        }
    };
    let output = match output {
        Err(_) => {
            return Err(diagnostic(
                Reason::ToolTimedOut,
                format!(
                    "{executable} did not respond within {} seconds.",
                    QUERY_TIMEOUT.as_secs()
                ),
            ));
        }
        Ok(Err(error)) if error.kind() == io::ErrorKind::NotFound => {
            return Err(diagnostic(
                Reason::ToolNotFound,
                format!("{executable} was not found on the daemon's PATH."),
            ));
        }
        Ok(Err(error)) => {
            return Err(diagnostic(
                Reason::ToolFailed,
                format!("Could not run {executable}: {error}"),
            ));
        }
        Ok(Ok(output)) => output,
    };
    if !output.status.success() {
        let error = String::from_utf8_lossy(&output.stderr);
        let stdout = String::from_utf8_lossy(&output.stdout);
        let message = if error.trim().is_empty() {
            stdout.trim()
        } else {
            error.trim()
        };
        let message: String = message.chars().take(500).collect();
        return Err(diagnostic(
            Reason::ToolFailed,
            format!("{executable} exited with {}. {message}", output.status),
        ));
    }
    if output.stdout.iter().all(u8::is_ascii_whitespace) {
        return Err(diagnostic(
            Reason::NoDevices,
            format!("{executable} reported no devices."),
        ));
    }
    parse(&output.stdout).ok_or_else(|| {
        diagnostic(
            Reason::InvalidOutput,
            format!("{executable} returned an unexpected GPU listing."),
        )
    })
}

async fn run(executable: &str) -> Result<io::Result<Output>, tokio::time::error::Elapsed> {
    tokio::time::timeout(
        QUERY_TIMEOUT,
        Command::new(executable)
            .args([
                "--query-gpu=uuid,name,utilization.gpu,memory.total,memory.used,temperature.gpu,power.draw,fan.speed",
                "--format=csv,noheader,nounits",
            ])
            .env("LC_ALL", "C")
            .kill_on_drop(true)
            .output(),
    ).await
}

fn diagnostic(reason: Reason, detail: String) -> rpc::GpuDiagnostic {
    rpc::GpuDiagnostic {
        reason: reason.into(),
        detail,
    }
}

fn parse(output: &[u8]) -> Option<rpc::GpuMetrics> {
    let mut reader = csv::ReaderBuilder::new()
        .has_headers(false)
        .trim(csv::Trim::All)
        .from_reader(output);
    let devices: Option<Vec<_>> = reader
        .records()
        .map(|row| {
            let row = row.ok()?;
            if row.len() != 8 || row[0].is_empty() {
                return None;
            }
            let number = |index: usize| {
                row[index]
                    .parse::<f32>()
                    .ok()
                    .filter(|value| value.is_finite() && *value >= 0.0)
            };
            let memory = |index: usize| row[index].parse::<u64>().ok()?.checked_mul(1_048_576);
            Some(rpc::GpuDevice {
                id: row[0].into(),
                name: row[1].into(),
                utilization_percent: number(2),
                memory_total_bytes: memory(3),
                memory_used_bytes: memory(4),
                temperature_celsius: number(5),
                power_watts: number(6),
                fan_speed_percent: number(7),
            })
        })
        .collect();
    devices
        .filter(|devices| !devices.is_empty())
        .map(|devices| rpc::GpuMetrics { devices })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_multiple_devices_and_preserves_missing_metrics() {
        let metrics = parse(b"GPU-a,\"Board, A\", 99, 24576, 1024, 76, 210.5, 47\nGPU-b, Board B, 0, 8192, 0, N/A, [Not Supported], N/A\nGPU-c, Board C, 0, 8192, 0, 32, 9.5, 0\n").unwrap();
        assert_eq!(metrics.devices.len(), 3);
        assert_eq!(metrics.devices[0].name, "Board, A");
        assert_eq!(metrics.devices[0].memory_used_bytes, Some(1_073_741_824));
        assert_eq!(metrics.devices[0].power_watts, Some(210.5));
        assert_eq!(metrics.devices[0].fan_speed_percent, Some(47.0));
        assert_eq!(metrics.devices[1].utilization_percent, Some(0.0));
        assert_eq!(metrics.devices[1].temperature_celsius, None);
        assert_eq!(metrics.devices[1].power_watts, None);
        assert_eq!(metrics.devices[1].fan_speed_percent, None);
        assert_eq!(metrics.devices[2].fan_speed_percent, Some(0.0));
    }
}

pub(super) struct NvidiaSmiSampler;

#[tonic::async_trait]
impl super::GpuSampler for NvidiaSmiSampler {
    async fn inventory(&self) -> Option<rpc::GpuInventory> {
        Some(rpc::GpuInventory {
            devices: metrics()
                .await
                .ok()?
                .devices
                .into_iter()
                .map(|device| rpc::GpuInfo {
                    id: device.id,
                    model: Some(device.name),
                    vendor: Some("NVIDIA".into()),
                    memory_bytes: device.memory_total_bytes,
                    unified_memory: None,
                })
                .collect(),
        })
    }

    async fn sample(&self) -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic> {
        metrics().await
    }
}

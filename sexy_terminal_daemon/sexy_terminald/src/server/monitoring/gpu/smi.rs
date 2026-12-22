use std::{
    process::Stdio,
    time::{Duration, Instant},
};

use tokio::{process::Command, sync::Mutex};

use super::rpc;

struct CachedReading {
    expires: Instant,
    metrics: Option<rpc::GpuMetrics>,
}

pub(super) async fn metrics() -> Option<rpc::GpuMetrics> {
    static CACHE: Mutex<Option<CachedReading>> = Mutex::const_new(None);
    let mut cache = CACHE.lock().await;
    if let Some(reading) = cache
        .as_ref()
        .filter(|reading| reading.expires > Instant::now())
    {
        return reading.metrics.clone();
    }
    let metrics = query().await;
    let delay = if metrics.is_some() {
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

async fn query() -> Option<rpc::GpuMetrics> {
    let output = tokio::time::timeout(
        Duration::from_millis(750),
        Command::new("nvidia-smi")
            .args([
                "--query-gpu=uuid,name,utilization.gpu,memory.total,memory.used,temperature.gpu,power.draw",
                "--format=csv,noheader,nounits",
            ])
            .env("LC_ALL", "C")
            .stdin(Stdio::null())
            .stderr(Stdio::null())
            .kill_on_drop(true)
            .output(),
    ).await.ok()?.ok()?;
    output
        .status
        .success()
        .then(|| parse(&output.stdout))
        .flatten()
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
            if row.len() != 7 || row[0].is_empty() {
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
        let metrics = parse(b"GPU-a,\"Board, A\", 99, 24576, 1024, 76, 210.5\nGPU-b, Board B, 0, 8192, 0, N/A, [Not Supported]\n").unwrap();
        assert_eq!(metrics.devices.len(), 2);
        assert_eq!(metrics.devices[0].name, "Board, A");
        assert_eq!(metrics.devices[0].memory_used_bytes, Some(1_073_741_824));
        assert_eq!(metrics.devices[0].power_watts, Some(210.5));
        assert_eq!(metrics.devices[1].utilization_percent, Some(0.0));
        assert_eq!(metrics.devices[1].temperature_celsius, None);
        assert_eq!(metrics.devices[1].power_watts, None);
    }
}

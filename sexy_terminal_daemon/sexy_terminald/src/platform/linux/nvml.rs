use std::sync::OnceLock;

use nvml_wrapper::{Nvml, enum_wrappers::device::TemperatureSensor};

use crate::{monitoring_rpc as rpc, server::monitoring::gpu::GpuSampler};

fn devices<T>(mut read: impl FnMut(nvml_wrapper::Device<'_>, String) -> T) -> Option<Vec<T>> {
    static DRIVER: OnceLock<Option<Nvml>> = OnceLock::new();
    let driver = DRIVER.get_or_init(|| Nvml::init().ok()).as_ref()?;
    let count = driver.device_count().ok()?;
    Some(
        (0..count)
            .filter_map(|index| {
                let device = driver.device_by_index(index).ok()?;
                let id = device.uuid().ok()?;
                Some(read(device, id))
            })
            .collect(),
    )
}

fn inventory() -> Option<rpc::GpuInventory> {
    Some(rpc::GpuInventory {
        devices: devices(|device, id| rpc::GpuInfo {
            id,
            model: device.name().ok(),
            vendor: Some("NVIDIA".into()),
            memory_bytes: device.memory_info().ok().map(|memory| memory.total),
            unified_memory: None,
        })?,
    })
}

fn metrics() -> Option<rpc::GpuMetrics> {
    Some(rpc::GpuMetrics {
        devices: devices(|device, id| {
            let memory = device.memory_info().ok();
            rpc::GpuDevice {
                id,
                name: device.name().unwrap_or_default(),
                utilization_percent: device
                    .utilization_rates()
                    .ok()
                    .map(|usage| usage.gpu as f32),
                memory_total_bytes: memory.as_ref().map(|memory| memory.total),
                memory_used_bytes: memory.map(|memory| memory.used),
                temperature_celsius: device
                    .temperature(TemperatureSensor::Gpu)
                    .ok()
                    .map(|value| value as f32),
                power_watts: device.power_usage().ok().map(|value| value as f32 / 1000.0),
                fan_speed_percent: device.fan_speed(0).ok().map(|value| value as f32),
            }
        })?,
    })
}

pub(crate) struct NvmlSampler;

#[tonic::async_trait]
impl GpuSampler for NvmlSampler {
    async fn inventory(&self) -> Option<rpc::GpuInventory> {
        tokio::task::spawn_blocking(inventory)
            .await
            .ok()
            .flatten()
            .filter(|inventory| !inventory.devices.is_empty())
    }

    async fn sample(&self) -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic> {
        tokio::task::spawn_blocking(metrics)
            .await
            .ok()
            .flatten()
            .filter(|metrics| !metrics.devices.is_empty())
            .ok_or_else(|| rpc::GpuDiagnostic {
                reason: rpc::gpu_diagnostic::Reason::Unknown.into(),
                detail: "NVML metrics are unavailable.".into(),
            })
    }
}

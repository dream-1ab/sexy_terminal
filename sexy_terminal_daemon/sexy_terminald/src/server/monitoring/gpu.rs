use super::rpc;

#[cfg(any(target_os = "linux", windows))]
mod smi;

#[cfg(target_os = "macos")]
pub(super) async fn inventory() -> Option<rpc::GpuInventory> {
    use objc2_metal::{MTLCopyAllDevices, MTLDevice};

    let devices = MTLCopyAllDevices();
    Some(rpc::GpuInventory {
        devices: (0..devices.count())
            .map(|index| {
                let device = devices.objectAtIndex(index);
                rpc::GpuInfo {
                    id: format!("metal:{:x}", device.registryID()),
                    model: Some(device.name().to_string()),
                    unified_memory: Some(device.hasUnifiedMemory()),
                    ..Default::default()
                }
            })
            .collect(),
    })
}

#[cfg(all(target_os = "linux", target_env = "gnu"))]
mod nvidia {
    use std::sync::OnceLock;

    use nvml_wrapper::{Nvml, enum_wrappers::device::TemperatureSensor};

    use super::rpc;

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

    pub(in crate::server::monitoring) fn inventory() -> Option<rpc::GpuInventory> {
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

    pub(in crate::server::monitoring) fn metrics() -> Option<rpc::GpuMetrics> {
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
}

#[cfg(any(target_os = "linux", windows))]
pub(super) async fn inventory() -> Option<rpc::GpuInventory> {
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    if let Some(inventory) = tokio::task::spawn_blocking(nvidia::inventory)
        .await
        .ok()
        .flatten()
        .filter(|inventory| !inventory.devices.is_empty())
    {
        return Some(inventory);
    }
    Some(rpc::GpuInventory {
        devices: smi::metrics()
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

#[cfg(not(any(target_os = "macos", target_os = "linux", windows)))]
pub(super) async fn inventory() -> Option<rpc::GpuInventory> {
    None
}

pub(super) async fn metrics() -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic> {
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    if let Some(metrics) = tokio::task::spawn_blocking(nvidia::metrics)
        .await
        .ok()
        .flatten()
        .filter(|metrics| !metrics.devices.is_empty())
    {
        return Ok(metrics);
    }
    #[cfg(any(target_os = "linux", windows))]
    return smi::metrics().await;
    #[cfg(not(any(target_os = "linux", windows)))]
    Err(rpc::GpuDiagnostic {
        reason: rpc::gpu_diagnostic::Reason::UnsupportedPlatform.into(),
        detail: if cfg!(target_os = "macos") {
            "Metal provides GPU inventory here. The daemon has no macOS live GPU collector.".into()
        } else {
            format!(
                "The daemon has no live GPU collector for {}.",
                std::env::consts::OS
            )
        },
    })
}

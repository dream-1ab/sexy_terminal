use super::rpc;

#[cfg(all(target_os = "linux", target_env = "gnu"))]
use crate::platform::linux::nvml;
#[cfg(target_os = "macos")]
use crate::platform::macos::metal;
#[cfg(any(target_os = "linux", windows))]
mod smi;

#[tonic::async_trait]
pub(crate) trait GpuSampler: Sync {
    async fn inventory(&self) -> Option<rpc::GpuInventory>;
    async fn sample(&self) -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic>;
}

const SAMPLERS: &[&dyn GpuSampler] = &[
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    &nvml::NvmlSampler,
    #[cfg(any(target_os = "linux", windows))]
    &smi::NvidiaSmiSampler,
    #[cfg(target_os = "macos")]
    &metal::MetalSampler,
];

pub(super) async fn inventory() -> Option<rpc::GpuInventory> {
    for sampler in SAMPLERS {
        if let Some(inventory) = sampler.inventory().await {
            return Some(inventory);
        }
    }
    None
}

pub(super) async fn metrics() -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic> {
    let mut diagnostic = unsupported();
    for sampler in SAMPLERS {
        match sampler.sample().await {
            Ok(metrics) => return Ok(metrics),
            Err(error) => diagnostic = error,
        }
    }
    Err(diagnostic)
}

pub(crate) fn unsupported() -> rpc::GpuDiagnostic {
    rpc::GpuDiagnostic {
        reason: rpc::gpu_diagnostic::Reason::UnsupportedPlatform.into(),
        detail: if cfg!(target_os = "macos") {
            "Metal provides GPU inventory here. The daemon has no macOS live GPU collector.".into()
        } else {
            format!(
                "The daemon has no live GPU collector for {}.",
                std::env::consts::OS
            )
        },
    }
}

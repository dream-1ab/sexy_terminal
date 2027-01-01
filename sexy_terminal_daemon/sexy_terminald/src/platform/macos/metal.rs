use crate::{
    monitoring_rpc as rpc,
    server::monitoring::gpu::{GpuSampler, unsupported},
};

pub(crate) struct MetalSampler;

#[tonic::async_trait]
impl GpuSampler for MetalSampler {
    async fn inventory(&self) -> Option<rpc::GpuInventory> {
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

    async fn sample(&self) -> Result<rpc::GpuMetrics, rpc::GpuDiagnostic> {
        Err(unsupported())
    }
}

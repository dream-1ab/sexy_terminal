pub(crate) mod filesystem;
#[cfg(target_env = "gnu")]
pub(crate) mod nvml;
pub(crate) mod startup;

pub(crate) fn wsl_nvidia_smi() -> Option<&'static str> {
    let executable = "/usr/lib/wsl/lib/nvidia-smi";
    std::path::Path::new(executable)
        .is_file()
        .then_some(executable)
}

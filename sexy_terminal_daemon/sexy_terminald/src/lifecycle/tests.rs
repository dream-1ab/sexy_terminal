use super::*;

#[test]
fn stage_is_versioned_atomic_and_reusable() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let root = dir.path();
    let current = root.join("launcher");
    let managed = paths::managed_executable(root, VERSION);
    let old = paths::managed_executable(root, "0.1.0");
    assert_eq!(managed.parent().unwrap(), root.join("bin").join(VERSION));
    fs::write(&current, b"old")?;
    stage_binary(&current, None, &old)?;
    stage_binary(&current, None, &managed)?;
    fs::write(&current, b"new")?;
    stage_binary(&current, Some(&current), &managed)?;
    assert_eq!(fs::read(old)?, b"old");
    assert_eq!(fs::read(&managed)?, b"new");
    let modified = managed.metadata()?.modified()?;
    stage_binary(&current, Some(&managed), &managed)?;
    assert_eq!(managed.metadata()?.modified()?, modified);
    assert_eq!(fs::read_dir(managed.parent().unwrap())?.count(), 1);
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(managed.metadata()?.permissions().mode() & 0o777, 0o700);
    }
    Ok(())
}

#[test]
fn install_rejects_an_unrelated_executable_without_replacing_the_target() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let root = dir.path();
    let current = root.join("daemon");
    let other = root.join("another");
    let managed = root.join("managed");
    fs::write(&current, b"daemon")?;
    fs::write(&other, b"change")?;
    fs::write(&managed, b"saved")?;
    for source in [Path::new("relative"), &other, &root.join("missing")] {
        let err = stage_binary(&current, Some(source), &managed).unwrap_err();
        assert_eq!(
            err.downcast_ref::<io::Error>().unwrap().kind(),
            io::ErrorKind::InvalidInput
        );
        assert_eq!(fs::read(&managed)?, b"saved");
    }
    Ok(())
}

#[test]
fn only_one_install_or_uninstall_can_mutate_a_user_registration() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let guard = lock(dir.path())?;
    let conflict = lock(dir.path()).unwrap_err();
    assert_eq!(
        conflict.downcast_ref::<io::Error>().unwrap().kind(),
        io::ErrorKind::WouldBlock
    );
    drop(guard);
    drop(lock(dir.path())?);
    Ok(())
}

#[test]
fn reinstall_restores_the_registered_config_unless_a_live_daemon_selects_another() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let root = dir.path();
    let default = root.join("default.json");
    let saved = root.join("user's config.json");
    let live = root.join("current.json");
    fs::write(&saved, "[]")?;
    fs::write(&live, "[]")?;
    let previous = Installation {
        version: "0.1.0".into(),
        workspace_config: saved.clone(),
    };
    write_file(
        &root.join("installed.json"),
        &serde_json::to_vec(&previous)?,
    )?;
    let upgrade = Installation::select(root, None, true, &default)?;
    assert_eq!(upgrade.version, VERSION);
    assert_eq!(upgrade.workspace_config, saved);
    let running = rpc::DaemonStatus {
        profiles: Some(live.to_string_lossy().into_owned()),
        ..Default::default()
    };
    assert_eq!(
        Installation::select(root, Some(&running), true, &default)?.workspace_config,
        live
    );
    fs::remove_file(&saved)?;
    assert!(Installation::select(root, None, true, &default).is_err());
    assert_eq!(
        Installation::select(root, None, false, &default)?.workspace_config,
        default
    );
    Ok(())
}

#[test]
fn status_distinguishes_installed_running_and_registered() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let root = dir.path();
    let managed = paths::managed_executable(root, VERSION);
    let record = Installation {
        version: VERSION.into(),
        workspace_config: root.join("registered.json"),
    };
    write_file(&root.join("installed.json"), &serde_json::to_vec(&record)?)?;
    let missing = snapshot_at(root, false, None)?;
    assert!(!missing.installed && missing.installed_version.is_empty());
    write_file(&managed, b"managed")?;
    let running = rpc::DaemonStatus {
        profiles: Some(root.join("active.json").to_string_lossy().into_owned()),
        executable: Some(root.join("older").to_string_lossy().into_owned()),
        version: "0.1.0".into(),
        ..Default::default()
    };
    let active = snapshot_at(root, true, Some(&running))?;
    assert!(active.installed && active.running && active.startup_registered);
    assert_eq!(active.installed_version, VERSION);
    assert_eq!(active.installed_executable, managed.to_string_lossy());
    assert_eq!(active.running_version, running.version);
    assert_eq!(active.running_executable, running.executable.unwrap());
    assert_eq!(active.workspace_config, running.profiles.unwrap());
    let disabled = snapshot_at(root, false, None)?;
    assert!(disabled.installed && !disabled.startup_registered && !disabled.running);
    assert!(disabled.running_executable.is_empty() && disabled.running_version.is_empty());
    assert_eq!(
        disabled.workspace_config,
        record.workspace_config.to_string_lossy()
    );
    Ok(())
}

#[test]
fn installation_record_cannot_escape_the_managed_directory() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let root = dir.path();
    for version in ["", "..", "1/../elsewhere", r"2\..\outside", "1:drive"] {
        let record = Installation {
            version: version.into(),
            workspace_config: root.join("file"),
        };
        write_file(&root.join("installed.json"), &serde_json::to_vec(&record)?)?;
        assert!(Installation::load(root).is_err());
    }
    Ok(())
}

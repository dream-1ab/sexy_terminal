use std::collections::{BTreeMap, VecDeque};

use crossterm::event::{Event, EventStream, KeyCode, KeyEventKind, KeyModifiers};
use ratatui::{
    layout::{Constraint, Layout, Rect},
    style::{Color, Style},
    widgets::{Block, Paragraph, Sparkline},
};
use tokio_stream::StreamExt;

use super::tui::{RestoreTerminal, printable};
use crate::{Result, monitoring_rpc as rpc};

const HISTORY: usize = 60;

pub(super) async fn run() -> Result<()> {
    let mut client = rpc::system_monitor_client::SystemMonitorClient::new(super::channel().await?);
    let hardware = client
        .get_hardware_info(rpc::HardwareInfoRequest {})
        .await?
        .into_inner();
    let mut readings = client
        .watch(rpc::MonitorRequest {
            include_processes: true,
        })
        .await?
        .into_inner();
    let mut terminal = ratatui::try_init()?;
    let _restore = RestoreTerminal;
    let mut events = EventStream::new();
    let mut dashboard = Dashboard::default();

    loop {
        terminal.draw(|frame| dashboard.draw(frame, &hardware))?;
        tokio::select! {
            reading = readings.message() => match reading? {
                Some(reading) => dashboard.update(reading),
                None => return Err("Monitoring stream closed".into()),
            },
            event = events.next() => match event.transpose()? {
                Some(Event::Key(key)) if key.kind != KeyEventKind::Release
                    && (matches!(key.code, KeyCode::Esc | KeyCode::Char('q'))
                        || (key.code == KeyCode::Char('c') && key.modifiers.contains(KeyModifiers::CONTROL))) => return Ok(()),
                Some(Event::Key(key)) if key.kind != KeyEventKind::Release => match key.code {
                    KeyCode::Up => dashboard.gpu_offset = dashboard.gpu_offset.saturating_sub(1),
                    KeyCode::Down => {
                        let count = dashboard.gpus(&hardware).len();
                        let (_, visible) = graph_layout(terminal.size()?.height, count);
                        dashboard.gpu_offset = (dashboard.gpu_offset + 1).min(count.saturating_sub(visible));
                    },
                    _ => {},
                },
                None => return Ok(()),
                _ => {}
            },
        }
    }
}

#[derive(Default)]
struct Dashboard {
    latest: Option<rpc::SystemSnapshot>,
    cpu: VecDeque<u64>,
    memory: VecDeque<u64>,
    gpu_history: BTreeMap<String, GpuHistory>,
    gpu_offset: usize,
}

impl Dashboard {
    fn update(&mut self, reading: rpc::SystemSnapshot) {
        if let Some(cpu) = &reading.cpu {
            record(&mut self.cpu, cpu.usage_percent);
        }
        if let Some(memory) = reading.memory.filter(|memory| memory.total_bytes > 0) {
            record(
                &mut self.memory,
                (100.0 * memory.used_bytes as f64 / memory.total_bytes as f64) as f32,
            );
        }
        if let Some(gpus) = &reading.gpus {
            for device in &gpus.devices {
                let history = self.gpu_history.entry(device.id.clone()).or_default();
                if let Some(utilization) = device.utilization_percent {
                    record(&mut history.utilization, utilization);
                }
                if let Some(percentage) = vram_percent(device) {
                    record(&mut history.vram, percentage);
                }
            }
        }
        self.latest = Some(reading);
    }

    fn draw(&mut self, frame: &mut ratatui::Frame, hardware: &rpc::HardwareInfo) {
        let latest = self.latest.as_ref();
        let count = self.gpus(hardware).len();
        let (graph_height, visible) = graph_layout(frame.area().height, count);
        self.gpu_offset = self.gpu_offset.min(count.saturating_sub(visible));
        let devices = self.gpus(hardware);
        let offset = self.gpu_offset;
        let gpu_height = graph_height + 1;
        let [header, graphs, gpu, processes, footer] = Layout::vertical([
            Constraint::Length(1),
            Constraint::Length(graph_height),
            Constraint::Length(2 + (visible as u16 * gpu_height).max(1)),
            Constraint::Min(0),
            Constraint::Length(1),
        ])
        .areas(frame.area());
        let [cpu, memory] =
            Layout::horizontal([Constraint::Percentage(50), Constraint::Percentage(50)])
                .areas(graphs);
        let model = hardware
            .logical_cpus
            .iter()
            .find_map(|cpu| cpu.model.as_deref())
            .unwrap_or("CPU");
        frame.render_widget(
            Paragraph::new(printable(&format!(
                "System Monitor  ·  {model}  ·  {} logical CPUs",
                hardware.logical_cpus.len()
            ))),
            header,
        );
        let cpu_title = latest.and_then(|reading| reading.cpu.as_ref()).map_or_else(
            || "CPU".into(),
            |cpu| format!("CPU {:.1}%", cpu.usage_percent),
        );
        let memory_title = latest.and_then(|reading| reading.memory).map_or_else(
            || "Memory".into(),
            |mem| {
                format!(
                    "RAM {:.1}/{:.1} GiB",
                    gib(mem.used_bytes),
                    gib(mem.total_bytes)
                )
            },
        );
        for (area, title, values, color) in [
            (cpu, cpu_title, &self.cpu, Color::Cyan),
            (memory, memory_title, &self.memory, Color::Green),
        ] {
            graph(frame, area, title, Some(values), color);
        }
        let title = if visible < devices.len() {
            format!(
                "GPUs · {}–{} of {} · ↑/↓ scroll",
                offset + 1,
                offset + visible,
                devices.len()
            )
        } else {
            "GPUs".into()
        };
        let block = Block::bordered().title(title);
        let inner = block.inner(gpu);
        frame.render_widget(block, gpu);
        if devices.is_empty() {
            let message = if hardware.gpus.is_some() {
                "No GPUs reported"
            } else {
                "GPU inventory and metrics unavailable"
            };
            frame.render_widget(Paragraph::new(message), inner);
        }
        for (index, (id, device)) in devices.iter().skip(offset).take(visible).enumerate() {
            let top = index as u16 * gpu_height;
            let row = Rect::new(
                inner.x,
                inner.y.saturating_add(top),
                inner.width,
                inner.height.saturating_sub(top).min(gpu_height),
            );
            draw_gpu(frame, row, id, device, self.gpu_history.get(*id));
        }
        let text = latest.map_or_else(
            || "Waiting for metrics…".into(),
            |reading| {
                let mut lines = vec![format!(
                    "{:>7} {:>8} {:>10}  Name",
                    "PID", "CPU %", "RAM MiB"
                )];
                lines.extend(
                    reading
                        .processes
                        .iter()
                        .take(usize::from(processes.height.saturating_sub(3)))
                        .map(|process| {
                            format!(
                                "{:>7} {:>8.1} {:>10.1}  {}",
                                process.pid,
                                process.cpu_usage_percent,
                                process.resident_memory_bytes as f64 / 1_048_576.0,
                                printable(&process.name)
                            )
                        }),
                );
                lines.join("\n")
            },
        );
        let title = latest.map_or_else(
            || "Processes".into(),
            |reading| format!("Top processes · {} total", reading.process_count),
        );
        frame.render_widget(
            Paragraph::new(text).block(Block::bordered().title(title)),
            processes,
        );
        frame.render_widget(Paragraph::new("Esc / q Return to sessions"), footer);
    }

    fn gpus<'a>(&'a self, hardware: &'a rpc::HardwareInfo) -> BTreeMap<&'a str, GpuView<'a>> {
        let mut devices = BTreeMap::new();
        if let Some(inventory) = &hardware.gpus {
            for gpu in &inventory.devices {
                devices
                    .entry(gpu.id.as_str())
                    .or_insert_with(GpuView::default)
                    .info = Some(gpu);
            }
        }
        if let Some(metrics) = self
            .latest
            .as_ref()
            .and_then(|reading| reading.gpus.as_ref())
        {
            for gpu in &metrics.devices {
                devices
                    .entry(gpu.id.as_str())
                    .or_insert_with(GpuView::default)
                    .metrics = Some(gpu);
            }
        }
        devices
    }
}

fn graph_layout(height: u16, count: usize) -> (u16, usize) {
    const MIN_GRAPH_HEIGHT: u16 = 8;
    const MAX_GRAPH_HEIGHT: u16 = 15;

    // Reserve space for the header, footer, GPU border and process list.
    let budget = height.saturating_sub(8);
    let gpu_budget = budget.saturating_sub(MIN_GRAPH_HEIGHT);
    let visible = count.min(usize::from(gpu_budget / (MIN_GRAPH_HEIGHT + 1)).max(1));
    let gpu_labels = visible as u16;
    let graph_height =
        (budget.saturating_sub(gpu_labels) / (gpu_labels + 1)).clamp(1, MAX_GRAPH_HEIGHT);
    (graph_height, visible)
}

fn record(history: &mut VecDeque<u64>, value: f32) {
    if history.len() == HISTORY {
        history.pop_front();
    }
    history.push_back(value.clamp(0.0, 100.0).round() as u64);
}

fn gib(bytes: u64) -> f64 {
    bytes as f64 / 1_073_741_824.0
}

#[derive(Default)]
struct GpuView<'a> {
    info: Option<&'a rpc::GpuInfo>,
    metrics: Option<&'a rpc::GpuDevice>,
}

#[derive(Default)]
struct GpuHistory {
    utilization: VecDeque<u64>,
    vram: VecDeque<u64>,
}

fn vram_percent(device: &rpc::GpuDevice) -> Option<f32> {
    let total = device.memory_total_bytes.filter(|total| *total != 0)?;
    Some((100.0 * device.memory_used_bytes? as f64 / total as f64) as f32)
}

fn draw_gpu(
    frame: &mut ratatui::Frame,
    area: Rect,
    id: &str,
    device: &GpuView<'_>,
    history: Option<&GpuHistory>,
) {
    let [label, charts] = Layout::vertical([Constraint::Length(1), Constraint::Min(0)]).areas(area);
    let [utilization, vram] =
        Layout::horizontal([Constraint::Percentage(50), Constraint::Percentage(50)]).areas(charts);
    let name = device
        .metrics
        .map(|metrics| metrics.name.as_str())
        .filter(|name| !name.is_empty())
        .or_else(|| device.info.and_then(|info| info.model.as_deref()))
        .unwrap_or(id);
    let mut details = vec![printable(name)];
    if device.info.and_then(|info| info.unified_memory) == Some(true) {
        details.push("unified memory".into());
    }
    if let Some(temperature) = device
        .metrics
        .and_then(|metrics| metrics.temperature_celsius)
    {
        details.push(format!("{temperature:.0} °C"));
    }
    if let Some(power) = device.metrics.and_then(|metrics| metrics.power_watts) {
        details.push(format!("{power:.1} W"));
    }
    frame.render_widget(Paragraph::new(details.join(" · ")), label);

    let utilization_value = device
        .metrics
        .and_then(|metrics| metrics.utilization_percent);
    let utilization_title = utilization_value.map_or_else(
        || "Utilization".into(),
        |value| format!("Utilization {value:.0}%"),
    );
    let vram_value = device
        .metrics
        .and_then(|metrics| Some((metrics.memory_used_bytes?, metrics.memory_total_bytes?)));
    let vram_title = vram_value.map_or_else(
        || "VRAM".into(),
        |(used, total)| format!("VRAM {:.1}/{:.1} GiB", gib(used), gib(total)),
    );
    graph(
        frame,
        utilization,
        utilization_title,
        history
            .filter(|_| utilization_value.is_some())
            .map(|values| &values.utilization),
        Color::Magenta,
    );
    graph(
        frame,
        vram,
        vram_title,
        history
            .filter(|_| device.metrics.and_then(vram_percent).is_some())
            .map(|values| &values.vram),
        Color::Yellow,
    );
}

fn graph(
    frame: &mut ratatui::Frame,
    area: Rect,
    title: String,
    history: Option<&VecDeque<u64>>,
    color: Color,
) {
    let block = Block::bordered().title(title);
    let Some(history) = history else {
        frame.render_widget(Paragraph::new("Unavailable").block(block), area);
        return;
    };
    let width = usize::from(area.width.saturating_sub(2));
    let values: Vec<_> = history
        .iter()
        .skip(history.len().saturating_sub(width))
        .copied()
        .collect();
    frame.render_widget(
        Sparkline::default()
            .block(block)
            .style(Style::default().fg(color))
            .max(100)
            .data(&values),
        area,
    );
}

#[cfg(test)]
mod tests {
    use super::*;
    use ratatui::{Terminal, backend::TestBackend};

    #[test]
    fn stacks_devices_and_places_their_graphs_side_by_side() {
        let mut dashboard = Dashboard::default();
        dashboard.update(rpc::SystemSnapshot {
            gpus: Some(rpc::GpuMetrics {
                devices: ["GPU Alpha", "GPU Beta"]
                    .into_iter()
                    .map(|name| rpc::GpuDevice {
                        id: name.into(),
                        name: name.into(),
                        utilization_percent: Some(99.0),
                        memory_used_bytes: Some(2 * 1_073_741_824),
                        memory_total_bytes: Some(4 * 1_073_741_824),
                        ..Default::default()
                    })
                    .collect(),
            }),
            ..Default::default()
        });
        let mut terminal = Terminal::new(TestBackend::new(100, 40)).unwrap();
        let frame = terminal
            .draw(|frame| dashboard.draw(frame, &rpc::HardwareInfo::default()))
            .unwrap();
        let rows: Vec<String> = frame
            .buffer
            .content
            .chunks(100)
            .map(|row| row.iter().map(|cell| cell.symbol()).collect())
            .collect();
        let alpha = rows
            .iter()
            .position(|row| row.contains("GPU Alpha"))
            .unwrap();
        let beta = rows
            .iter()
            .position(|row| row.contains("GPU Beta"))
            .unwrap();
        assert!(beta >= alpha + 9);
        let summary_top = rows
            .iter()
            .position(|row| row.contains("CPU") && row.contains("Memory"))
            .unwrap();
        let summary_bottom = rows
            .iter()
            .enumerate()
            .skip(summary_top + 1)
            .find(|(_, row)| row.starts_with('└'))
            .unwrap()
            .0;
        assert_eq!(summary_bottom - summary_top + 1, beta - alpha - 1);
        for row in [alpha + 1, beta + 1] {
            assert!(
                rows[row].find("Utilization 99%").unwrap()
                    < rows[row].find("VRAM 2.0/4.0 GiB").unwrap()
            );
        }
    }
}

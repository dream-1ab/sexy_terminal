use crossterm::event::{Event, EventStream, KeyCode, KeyEventKind, KeyModifiers};
use ratatui::{
    layout::{Constraint, Layout},
    style::{Modifier, Style},
    widgets::{Block, List, ListItem, ListState, Paragraph},
};
use tokio_stream::StreamExt;

use crate::{Result, client, rpc};

enum Action {
    Monitor,
    Attach(rpc::SessionRef),
    Create(Vec<String>),
    Remove(rpc::SessionRef),
    Stop(rpc::SessionRef),
    Restart(rpc::SessionRef),
    Quit,
}

pub async fn run() -> Result<()> {
    let mut client = client::connect().await?;
    let mut selected = 0;
    let mut notice = String::new();

    loop {
        match browse(&mut client, &mut selected, &notice).await? {
            Action::Quit => return Ok(()),
            Action::Monitor => {
                notice = match client::monitoring::run().await {
                    Ok(()) => String::new(),
                    Err(error) => error.to_string(),
                };
            }
            Action::Attach(session) => {
                notice = match client::attach(client.clone(), session).await {
                    Ok(()) => String::new(),
                    Err(error) => error.to_string(),
                };
            }
            Action::Stop(session) => {
                notice = match client.stop_session(session).await {
                    Ok(_) => "Session stopped".into(),
                    Err(error) => error.message().into(),
                };
            }
            Action::Restart(session) => {
                notice = match client.restart_session(session).await {
                    Ok(_) => "Session restart requested".into(),
                    Err(error) => error.message().into(),
                };
            }
            Action::Remove(session) => {
                let label = printable(&format!("{}/{}", session.workspace, session.name));
                let prompt = format!("Delete {label} and stop its process?");
                if inquire::Confirm::new(&prompt)
                    .with_default(false)
                    .prompt_skippable()?
                    == Some(true)
                {
                    notice = match client.remove(session).await {
                        Ok(_) => format!("Deleted {label}"),
                        Err(error) => error.message().into(),
                    };
                }
            }
            Action::Create(workspaces) => {
                let Some(session) = prompt_session(workspaces)? else {
                    continue;
                };
                let label = format!("{}/{}", session.workspace, session.name);
                notice = match client
                    .create(rpc::CreateSession {
                        session: Some(session),
                        ..Default::default()
                    })
                    .await
                {
                    Ok(_) => format!("Created {label}"),
                    Err(error) => error.message().into(),
                };
            }
        }
    }
}

fn prompt_name(label: &str) -> Result<Option<String>> {
    Ok(inquire::Text::new(label)
        .with_validator(|value: &str| {
            if value.trim().is_empty() {
                Ok(inquire::validator::Validation::Invalid(
                    "Enter a name".into(),
                ))
            } else {
                Ok(inquire::validator::Validation::Valid)
            }
        })
        .prompt_skippable()?
        .map(|name| name.trim().to_owned()))
}

fn prompt_session(workspaces: Vec<String>) -> Result<Option<rpc::SessionRef>> {
    let workspace = if workspaces.is_empty() {
        prompt_name("New workspace name")?
    } else {
        let choices = std::iter::once("Create new workspace".to_owned())
            .chain(
                workspaces
                    .iter()
                    .map(|name| format!("Existing: {}", printable(name))),
            )
            .collect();
        match inquire::Select::new("Workspace for this session", choices).raw_prompt_skippable()? {
            Some(choice) if choice.index == 0 => prompt_name("New workspace name")?,
            Some(choice) => Some(workspaces[choice.index - 1].clone()),
            None => None,
        }
    };
    let Some(workspace) = workspace else {
        return Ok(None);
    };
    Ok(prompt_name("Session name")?.map(|name| rpc::SessionRef { workspace, name }))
}

async fn browse(client: &mut client::Client, selected: &mut usize, notice: &str) -> Result<Action> {
    let mut listing = client.list(rpc::Empty {}).await?.into_inner();
    let mut terminal = ratatui::try_init()?;
    let _restore = RestoreTerminal;
    let mut state = ListState::default();
    let mut events = EventStream::new();

    loop {
        *selected = (*selected).min(listing.sessions.len());
        state.select(Some(*selected));
        terminal.draw(|frame| draw(frame, &listing, &mut state, notice))?;
        match events.next().await.transpose()? {
            Some(Event::Key(key)) if key.kind != KeyEventKind::Release => match key.code {
                KeyCode::Esc | KeyCode::Char('q') => return Ok(Action::Quit),
                KeyCode::Char('c') if key.modifiers.contains(KeyModifiers::CONTROL) => {
                    return Ok(Action::Quit);
                }
                KeyCode::Up => *selected = selected.saturating_sub(1),
                KeyCode::Down => *selected = selected.saturating_add(1),
                KeyCode::Char('n') => return Ok(Action::Create(listing.workspaces)),
                KeyCode::Char('r') => listing = client.list(rpc::Empty {}).await?.into_inner(),
                KeyCode::Enter if *selected == 0 => return Ok(Action::Monitor),
                KeyCode::Enter | KeyCode::Char('d' | 's' | 'R') | KeyCode::Delete => {
                    if let Some(session) = listing
                        .sessions
                        .get(selected.checked_sub(1).unwrap_or(usize::MAX))
                        .and_then(|entry| entry.session.clone())
                    {
                        return Ok(match key.code {
                            KeyCode::Enter => Action::Attach(session),
                            KeyCode::Char('s') => Action::Stop(session),
                            KeyCode::Char('R') => Action::Restart(session),
                            _ => Action::Remove(session),
                        });
                    }
                }
                _ => {}
            },
            None => return Ok(Action::Quit),
            _ => {}
        }
    }
}

pub(super) struct RestoreTerminal;

impl Drop for RestoreTerminal {
    fn drop(&mut self) {
        let _ = ratatui::try_restore();
    }
}

fn draw(
    frame: &mut ratatui::Frame,
    listing: &rpc::SessionList,
    state: &mut ListState,
    notice: &str,
) {
    let [header, workspaces, sessions, status, footer] = Layout::vertical([
        Constraint::Length(1),
        Constraint::Length(1),
        Constraint::Min(0),
        Constraint::Length(1),
        Constraint::Length(2),
    ])
    .areas(frame.area());
    frame.render_widget(
        Paragraph::new("Sexy Terminal").style(Style::default().add_modifier(Modifier::BOLD)),
        header,
    );
    let names = printable(&listing.workspaces.join(", "));
    frame.render_widget(Paragraph::new(format!("Workspaces: {names}")), workspaces);

    let items = listing.sessions.iter().map(|entry| {
        let name = entry
            .session
            .as_ref()
            .map(|session| printable(&format!("{}/{}", session.workspace, session.name)))
            .unwrap_or_default();
        let status = if entry.running { "running" } else { "stopped" };
        ListItem::new(format!("{name} [{status}]"))
    });
    let title = if listing.sessions.is_empty() {
        "Sessions (press n to create)"
    } else {
        "Sessions"
    };
    let list = List::new(std::iter::once(ListItem::new("System Monitor")).chain(items))
        .block(Block::bordered().title(title))
        .highlight_symbol("› ")
        .highlight_style(Style::default().add_modifier(Modifier::REVERSED));
    frame.render_stateful_widget(list, sessions, state);

    frame.render_widget(Paragraph::new(printable(notice)), status);
    frame.render_widget(
        Paragraph::new(
            "↑/↓ Select  ·  Enter Open  ·  s Stop  ·  Shift+R Restart\nn New  ·  d Delete  ·  r Refresh  ·  q Quit",
        ),
        footer,
    );
}

pub(super) fn printable(text: &str) -> String {
    text.chars().filter(|ch| !ch.is_control()).collect()
}

#[path = "../discovery.rs"]
mod discovery;

fn main() -> anyhow::Result<()> {
    serde_json::to_writer(std::io::stdout(), &discovery::games()?)?;
    Ok(())
}

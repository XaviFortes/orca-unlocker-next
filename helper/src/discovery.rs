use anyhow::{Context, Result};
use serde::Serialize;
use std::collections::BTreeMap;
#[cfg(test)]
use std::fs;

#[derive(Serialize)]
pub(crate) struct GamesResponse {
    unavailable: Vec<String>,
    steam_root: String,
    games: Vec<GameRecord>,
}

#[derive(Serialize)]
struct GameRecord {
    app_id: u32,
    name: String,
    install_dir: String,
}

pub(crate) fn games() -> Result<GamesResponse> {
    let steam = steamlocate::locate().context("Steam installation was not found")?;
    scan_games(&steam)
}

fn scan_games(steam: &steamlocate::SteamDir) -> Result<GamesResponse> {
    let mut unavailable = Vec::new();
    let mut readable = false;
    let mut first_error = None;
    let mut games = BTreeMap::<u32, GameRecord>::new();

    for library in steam
        .libraries()
        .context("could not read Steam libraries")?
    {
        let library = match library {
            Ok(library) => library,
            Err(error) => {
                eprintln!("warning: skipping unavailable Steam library: {error}");
                unavailable.push(error.to_string());
                first_error.get_or_insert(error);
                continue;
            }
        };
        readable = true;
        for app in library.apps() {
            let app = match app {
                Ok(app) => app,
                Err(error) => {
                    eprintln!("warning: skipping unreadable app manifest: {error}");
                    continue;
                }
            };

            let install_dir = library
                .path()
                .join("steamapps")
                .join("common")
                .join(&app.install_dir);

            if !install_dir.is_dir() {
                continue;
            }

            games.insert(
                app.app_id,
                GameRecord {
                    app_id: app.app_id,
                    name: app
                        .name
                        .unwrap_or_else(|| format!("Steam App {}", app.app_id)),
                    install_dir: install_dir.to_string_lossy().into_owned(),
                },
            );
        }
    }

    if !readable {
        if let Some(error) = first_error {
            return Err(error).context("could not read any Steam library");
        }
    }

    Ok(GamesResponse {
        unavailable,
        steam_root: steam.path().to_string_lossy().into_owned(),
        games: games.into_values().collect(),
    })
}

#[cfg(test)]
mod discovery_tests {
    use super::*;
    use std::env;

    #[test]
    fn disconnected_libraries_do_not_hide_local_games() -> Result<()> {
        let root = env::temp_dir().join(format!("orca-next-discovery-{}", std::process::id()));
        fs::create_dir(&root)?;
        let apps = root.join("steamapps");
        fs::create_dir_all(apps.join("common/Local Game"))?;
        let steam = steamlocate::SteamDir::from_dir(&root)?;
        let index = apps.join("libraryfolders.vdf");
        assert!(scan_games(&steam).is_err());

        let local = root.display();
        let offline = format!(r#""0" {{ "path" "{local}/NVME/SteamLibrary" }}"#);
        fs::write(&index, format!(r#""libraryfolders" {{ {offline} }}"#))?;
        assert!(scan_games(&steam).is_err());

        fs::write(
            &index,
            format!(
                r#""libraryfolders" {{
                {offline}
                "1" {{ "path" "{local}" }}
                "2" {{ "path" "{local}/OtherDrive" }}
            }}"#
            ),
        )?;
        assert!(scan_games(&steam)?.games.is_empty());
        fs::write(
            apps.join("appmanifest_42.acf"),
            r#""AppState" { "appid" "42" "name" "Local Game" "installdir" "Local Game" }"#,
        )?;
        let result = scan_games(&steam)?;
        fs::remove_dir_all(&root)?;
        assert_eq!(result.unavailable.len(), 2);
        assert_eq!(result.games.len(), 1);
        assert_eq!(result.games[0].app_id, 42);
        Ok(())
    }
}

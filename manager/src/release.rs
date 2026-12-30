use crate::ruby::RunResult;
use clap::Subcommand;
use std::fmt;
use std::fs;
use std::path::{Path, PathBuf};
use std::process;
use std::str::FromStr;

const CHANGELOG_PATH: &str = "Changelog.md";
const GEM_DIRECTORY: &str = "target/gems";
const GITHUB_REPOSITORY: &str = "mbj/mutant";
const UNRELEASED_HEADING: &str = "# unreleased";
const VERSION_PATH: &str = "ruby/VERSION";

/// Directory and name of each gem
///
/// The other gems depend on the exact version of mutant, so it has to be first.
const GEMS: &[(&str, &str)] = &[
    ("ruby", "mutant"),
    ("ruby", "mutant-rspec"),
    ("ruby", "mutant-minitest"),
    ("ruby", "mutant-test-unit"),
    ("ruby", "mutant-tldr"),
    ("plugins/mutant-rails", "mutant-rails"),
    ("plugins/mutant-sql", "mutant-sql"),
];

type Result<T> = std::result::Result<T, String>;

#[derive(Debug, Subcommand)]
pub enum Command {
    /// Set the version in the changelog, the version file and the lockfiles
    Prepare {
        /// Version to release, as in 0.18.0
        version: Version,
    },
    /// Tag the commit, push all gems to rubygems.org and create the GitHub release
    ///
    /// Skips the steps that are already done, so it can run again after a failure. To
    /// continue after other changes were merged to main, check out the tag first.
    Publish {
        /// Verify and build, but do not push anything
        #[arg(long)]
        dry_run: bool,
    },
}

impl Command {
    pub fn run(self) -> RunResult {
        let result = match self {
            Self::Prepare { version } => prepare(version),
            Self::Publish { dry_run } => publish(dry_run),
        };

        match result {
            Ok(()) => RunResult::Success,
            Err(message) => {
                eprintln!("{message}");
                RunResult::Failure
            }
        }
    }
}

#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct Version {
    major: u32,
    minor: u32,
    patch: u32,
}

impl Version {
    fn tag(self) -> String {
        format!("v{self}")
    }
}

impl fmt::Display for Version {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}.{}.{}", self.major, self.minor, self.patch)
    }
}

impl FromStr for Version {
    type Err = String;

    fn from_str(input: &str) -> Result<Self> {
        let parts = input
            .split('.')
            .map(str::parse)
            .collect::<std::result::Result<Vec<u32>, _>>();

        match parts.as_deref() {
            Ok(&[major, minor, patch]) => Ok(Self {
                major,
                minor,
                patch,
            }),
            _ => Err(format!(
                "invalid version: {input:?}, expected MAJOR.MINOR.PATCH"
            )),
        }
    }
}

fn prepare(version: Version) -> Result<()> {
    let current = current_version()?;

    if version <= current {
        return Err(format!(
            "{version} is not newer than the current version {current}"
        ));
    }

    let date = capture("date", &["+%Y-%m-%d"])?;
    let changelog = release_changelog(&read(CHANGELOG_PATH)?, version, &date)?;
    let lockfiles = lockfile_paths()?
        .into_iter()
        .map(|path| Ok((update_lockfile(&read(&path)?, current, version), path)))
        .collect::<Result<Vec<_>>>()?;

    write(CHANGELOG_PATH, &changelog)?;
    write(VERSION_PATH, &format!("{version}\n"))?;

    for (contents, path) in lockfiles {
        write(path, &contents)?;
    }

    println!("Prepared the release of {version}.");
    println!("Merge these changes to main, then run: manager release publish");

    Ok(())
}

fn publish(dry_run: bool) -> Result<()> {
    let version = current_version()?;
    let tag = version.tag();
    let notes = release_notes(&read(CHANGELOG_PATH)?, version)?;

    verify_origin()?;
    verify_clean()?;
    let tagged = verify_tag(&tag)?;

    // The tag marks the commit of a release that has started, whatever happens on main
    if !tagged {
        verify_latest()?;
        verify_unpublished(version)?;
    }

    run("gh", &["auth", "status"], ".")?;

    // Build everything first, as there is no way to take back a pushed gem
    for (directory, gem) in GEMS {
        build_gem(directory, gem, version)?;
    }

    if dry_run {
        println!("Release notes of {tag}:\n\n{notes}");
        println!("Dry run, not pushing anything.");
        return Ok(());
    }

    // Tag first, so that a release that fails halfway can continue from the same commit
    if tagged {
        println!("{tag} is already tagged");
    } else {
        run(
            "git",
            &["push", "origin", &format!("HEAD:refs/tags/{tag}")],
            ".",
        )?;
    }

    for (_directory, gem) in GEMS {
        if is_published(gem, version) {
            println!("{gem} {version} is already on rubygems.org");
        } else {
            run("gem", &["push", &gem_path(gem, version)], ".")?;
        }
    }

    create_github_release(&tag, &notes)
}

/// The tag and the GitHub release have to be in the same repository
fn verify_origin() -> Result<()> {
    let urls = capture(
        "git",
        &["config", "--get-regexp", r"^remote\.origin\.(push)?url$"],
    )?;

    match urls
        .lines()
        .filter_map(|line| line.split_once(' '))
        .find(|(_, url)| !is_release_repository(url))
    {
        None => Ok(()),
        Some((key, url)) => Err(format!("{key} is {url} instead of {GITHUB_REPOSITORY}.")),
    }
}

fn is_release_repository(url: &str) -> bool {
    let url = url.trim_end_matches('/');

    url.strip_suffix(".git")
        .unwrap_or(url)
        .strip_suffix(GITHUB_REPOSITORY)
        .is_some_and(|host| host.ends_with("github.com/") || host.ends_with("github.com:"))
}

fn verify_clean() -> Result<()> {
    let status = ["status", "--porcelain", "--untracked-files=all"];

    if !capture("git", &status)?.is_empty() {
        return Err("The working directory has uncommitted changes.".to_string());
    }

    // The mutant gem contains all files of the directory, including ignored ones
    let ignored = capture(
        "git",
        &[&status[..], &["--ignored", "--", "ruby/lib"]].concat(),
    )?;

    if ignored.is_empty() {
        Ok(())
    } else {
        Err(format!("ruby/lib contains ignored files:\n{ignored}"))
    }
}

/// The commit to release has to be the one everybody else sees on main
fn verify_latest() -> Result<()> {
    run("git", &["fetch", "--quiet", "origin", "main"], ".")?;

    if head()? != capture("git", &["rev-parse", "FETCH_HEAD"])? {
        return Err("The current commit is not the latest commit of main.".to_string());
    }

    Ok(())
}

/// Publishing starts with the tag, so gems without one are from an unknown commit
fn verify_unpublished(version: Version) -> Result<()> {
    match GEMS
        .iter()
        .find(|(_directory, gem)| is_published(gem, version))
    {
        None => Ok(()),
        Some((_directory, gem)) => Err(format!(
            "{gem} {version} is already on rubygems.org, but {} does not exist.",
            version.tag()
        )),
    }
}

/// Returns if the tag exists on the current commit
fn verify_tag(tag: &str) -> Result<bool> {
    let output = capture("git", &["ls-remote", "origin", &format!("refs/tags/{tag}")])?;

    match output.split_whitespace().next() {
        None => Ok(false),
        Some(commit) if commit == head()? => Ok(true),
        Some(commit) => Err(format!("{tag} already exists, on {commit}.")),
    }
}

fn head() -> Result<String> {
    capture("git", &["rev-parse", "HEAD"])
}

fn build_gem(directory: &str, gem: &str, version: Version) -> Result<()> {
    fs::create_dir_all(GEM_DIRECTORY)
        .map_err(|error| format!("Failed to create {GEM_DIRECTORY}: {error}"))?;

    // Absolute, as the gems are built in different directories
    let output = std::path::absolute(gem_path(gem, version))
        .map_err(|error| format!("Failed to resolve {GEM_DIRECTORY}: {error}"))?;

    run(
        "gem",
        &[
            "build",
            &format!("{gem}.gemspec"),
            "--output",
            &output.to_string_lossy(),
        ],
        directory,
    )
}

fn gem_path(gem: &str, version: Version) -> String {
    format!("{GEM_DIRECTORY}/{gem}-{version}.gem")
}

fn is_published(gem: &str, version: Version) -> bool {
    succeeds(
        "gem",
        &[
            "specification",
            gem,
            "--version",
            &version.to_string(),
            "--remote",
        ],
    )
}

fn create_github_release(tag: &str, notes: &str) -> Result<()> {
    if succeeds("gh", &["release", "view", tag, "--repo", GITHUB_REPOSITORY]) {
        println!("The GitHub release {tag} already exists");
        return Ok(());
    }

    run(
        "gh",
        &[
            "release",
            "create",
            tag,
            "--repo",
            GITHUB_REPOSITORY,
            "--title",
            tag,
            "--notes",
            notes,
            "--verify-tag",
        ],
        ".",
    )
}

fn current_version() -> Result<Version> {
    read(VERSION_PATH)?.trim().parse()
}

fn lockfile_paths() -> Result<Vec<PathBuf>> {
    let directory = "ruby/test_app";
    let error = |error| format!("Failed to list {directory}: {error}");
    let mut paths = vec![PathBuf::from("ruby/Gemfile.lock")];

    for entry in fs::read_dir(directory).map_err(error)? {
        let path = entry.map_err(error)?.path().join("Gemfile.lock");

        if path.exists() {
            paths.push(path);
        }
    }

    Ok(paths)
}

/// Give the unreleased changes a version
fn release_changelog(changelog: &str, version: Version, date: &str) -> Result<String> {
    let changes = changelog
        .strip_prefix(UNRELEASED_HEADING)
        .filter(|changes| changes.starts_with('\n'))
        .ok_or_else(|| format!("{CHANGELOG_PATH} does not start with {UNRELEASED_HEADING:?}."))?;

    Ok(format!("# {} {date}{changes}", version.tag()))
}

/// Change the version of the mutant gems, whose names all start with `mutant`
fn update_lockfile(lockfile: &str, current: Version, version: Version) -> String {
    lockfile
        .split_inclusive('\n')
        .map(|line| {
            if line.trim_start().starts_with("mutant") {
                line.replace(&format!("({current})"), &format!("({version})"))
                    .replace(&format!("(= {current})"), &format!("(= {version})"))
            } else {
                line.to_string()
            }
        })
        .collect()
}

/// The changes of the version, which has to be the latest one in the changelog
fn release_notes(changelog: &str, version: Version) -> Result<String> {
    let (heading, changes) = changelog.split_once('\n').unwrap_or((changelog, ""));

    if !heading.starts_with(&format!("# {} ", version.tag())) {
        return Err(format!(
            "{CHANGELOG_PATH} starts with {heading:?} instead of the changes of {version}."
        ));
    }

    let changes = changes.split("\n# ").next().unwrap_or_default().trim();
    let blob_url = format!(
        "](https://github.com/{GITHUB_REPOSITORY}/blob/{}/",
        version.tag()
    );

    Ok(unwrap_lines(changes).replace("](/", &blob_url))
}

/// Join the lines of each paragraph, as GitHub releases show line breaks
fn unwrap_lines(markdown: &str) -> String {
    let mut in_code = false;
    let mut in_paragraph = false;
    let mut output = String::new();

    for line in markdown.lines() {
        let text = line.trim();
        let fence = text.starts_with("```");

        if in_paragraph && !fence && !text.is_empty() && !starts_block(text) {
            output.push(' ');
            output.push_str(text);
            continue;
        }

        if !output.is_empty() {
            output.push('\n');
        }

        output.push_str(line);
        in_code ^= fence;
        in_paragraph = !in_code && !fence && !text.is_empty();
    }

    output
}

fn starts_block(text: &str) -> bool {
    ["* ", "- ", "#", "|"]
        .iter()
        .any(|prefix| text.starts_with(prefix))
        || text
            .split_once(". ")
            .is_some_and(|(number, _)| number.parse::<u8>().is_ok())
}

fn read(path: impl AsRef<Path>) -> Result<String> {
    let path = path.as_ref();

    fs::read_to_string(path).map_err(|error| format!("Failed to read {}: {error}", path.display()))
}

fn write(path: impl AsRef<Path>, contents: &str) -> Result<()> {
    let path = path.as_ref();

    fs::write(path, contents)
        .map_err(|error| format!("Failed to write {}: {error}", path.display()))
}

fn run(program: &str, arguments: &[&str], directory: &str) -> Result<()> {
    let status = process::Command::new(program)
        .args(arguments)
        .current_dir(directory)
        .status()
        .map_err(|error| format!("Failed to run {program}: {error}"))?;

    if status.success() {
        Ok(())
    } else {
        Err(format!("{program} {} failed: {status}", arguments[0]))
    }
}

fn capture(program: &str, arguments: &[&str]) -> Result<String> {
    let output = process::Command::new(program)
        .args(arguments)
        .stderr(process::Stdio::inherit())
        .output()
        .map_err(|error| format!("Failed to run {program}: {error}"))?;

    if output.status.success() {
        Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
    } else {
        Err(format!(
            "{program} {} failed: {}",
            arguments[0], output.status
        ))
    }
}

fn succeeds(program: &str, arguments: &[&str]) -> bool {
    process::Command::new(program)
        .args(arguments)
        .output()
        .is_ok_and(|output| output.status.success())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn version(input: &str) -> Version {
        input.parse().unwrap()
    }

    #[test]
    fn parses_versions() {
        assert_eq!(version("0.18.0").to_string(), "0.18.0");
        assert_eq!(version("0.18.0").tag(), "v0.18.0");

        for input in ["", "0.18", "0.18.0.1", "v0.18.0", "0.18.0.pre"] {
            assert!(input.parse::<Version>().is_err(), "{input}");
        }
    }

    #[test]
    fn recognizes_the_repository_of_the_release() {
        for url in [
            "https://github.com/mbj/mutant",
            "https://github.com/mbj/mutant.git",
            "git@github.com:mbj/mutant.git",
            "ssh://git@github.com/mbj/mutant/",
        ] {
            assert!(is_release_repository(url), "{url}");
        }

        for url in [
            "https://github.com/fork/mutant.git",
            "https://github.com/other-mbj/mutant",
            "https://github.com/mbj/mutant-fork",
            "/home/mbj/mutant",
        ] {
            assert!(!is_release_repository(url), "{url}");
        }
    }

    #[test]
    fn compares_versions_by_number() {
        assert!(version("0.10.0") > version("0.9.9"));
    }

    #[test]
    fn releases_the_unreleased_changes() {
        assert_eq!(
            release_changelog(
                "# unreleased\n\n* New\n\n# v0.17.1 2026-10-21\n",
                version("0.18.0"),
                "2026-12-30"
            ),
            Ok("# v0.18.0 2026-12-30\n\n* New\n\n# v0.17.1 2026-10-21\n".to_string())
        );
    }

    #[test]
    fn requires_unreleased_changes() {
        for changelog in ["# v0.17.1 2026-10-21\n\n* Old\n", "# unreleased changes\n"] {
            assert!(release_changelog(changelog, version("0.18.0"), "2026-12-30").is_err());
        }
    }

    #[test]
    fn updates_only_mutant_gems_in_lockfiles() {
        let lockfile = "    mutant (0.17.1)\n    mutant-rspec (0.17.1)\n      mutant (= 0.17.1)\n    other (0.17.1)\n";

        assert_eq!(
            update_lockfile(lockfile, version("0.17.1"), version("0.18.0")),
            "    mutant (0.18.0)\n    mutant-rspec (0.18.0)\n      mutant (= 0.18.0)\n    other (0.17.1)\n"
        );
    }

    #[test]
    fn extracts_the_notes_of_the_latest_version() {
        let changelog = "# v0.18.0 2026-12-30\n\n* See [docs](/docs/a.md)\n  and [#1](https://example.com/1)\n\n# v0.17.1 2026-10-21\n\n* Old\n";

        assert_eq!(
            release_notes(changelog, version("0.18.0")),
            Ok("* See [docs](https://github.com/mbj/mutant/blob/v0.18.0/docs/a.md) and [#1](https://example.com/1)".to_string())
        );
        assert!(release_notes(changelog, version("0.17.1")).is_err());
        assert!(release_notes("# unreleased\n\n* New\n", version("0.18.0")).is_err());
    }

    #[test]
    fn joins_only_the_lines_of_paragraphs() {
        assert_eq!(
            unwrap_lines(
                "* One\n  two:\n  - three\n    four\n  1. five\n\n  ```ruby\n  a\n  b\n  ```\n  six\n  seven\n\n* Eight"
            ),
            "* One two:\n  - three four\n  1. five\n\n  ```ruby\n  a\n  b\n  ```\n  six seven\n\n* Eight"
        );
    }
}

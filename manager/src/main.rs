use clap::{Parser, Subcommand};
use std::num::NonZeroU32;

mod release;
mod ruby;

#[derive(Parser)]
#[command(name = "manager")]
#[command(about = "Mutant development manager")]
struct Cli {
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Prepare and publish releases
    Release {
        #[command(subcommand)]
        command: release::Command,
    },
    /// Execute commands in Ruby environment
    Ruby {
        #[arg(long, default_value = "host")]
        ruby_runtime: ruby::Runtime,

        /// Run command multiple times
        #[arg(long)]
        rerun: Option<NonZeroU32>,

        /// Concurrency for reruns (defaults to number of CPUs)
        #[arg(long)]
        jobs: Option<NonZeroU32>,

        #[command(subcommand)]
        command: ruby::Command,
    },
}

fn main() -> ruby::RunResult {
    let cli = Cli::parse();

    match cli.command {
        Command::Release { command } => command.run(),
        Command::Ruby {
            ruby_runtime,
            rerun,
            jobs,
            command,
        } => {
            let runs = rerun.map(|n| n.get()).unwrap_or(1);

            let jobs = jobs.map(|n| n.get()).unwrap_or_else(|| {
                std::thread::available_parallelism()
                    .map(|parallelism| parallelism.get() as u32)
                    .unwrap_or_else(|_| {
                        log::warn!("Could not determine CPU count, defaulting to 1 job");
                        1
                    })
            });

            let rerun_config = ruby::RerunConfig { runs, jobs };
            command.run(ruby_runtime, rerun_config)
        }
    }
}

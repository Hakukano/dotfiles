use std::process::ExitCode;

use inquire::InquireError;

mod models;
mod views;

fn main() -> ExitCode {
    let models = models::Models::new();

    match views::run(&models) {
        Ok(()) | Err(InquireError::OperationCanceled | InquireError::OperationInterrupted) => {
            ExitCode::SUCCESS
        }
        Err(err) => {
            eprintln!("{err}");
            ExitCode::FAILURE
        }
    }
}

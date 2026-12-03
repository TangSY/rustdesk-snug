#[cfg(windows)]
mod host;

#[cfg(windows)]
fn main() -> std::io::Result<()> {
    let mut args = std::env::args_os().skip(1);
    match (args.next(), args.next()) {
        (None, None) => host::run(),
        (Some(argument), None) if argument == "--diagnose" => host::diagnose(),
        (Some(argument), None) if argument == "--help" => {
            println!("Usage: rustdesk-snug-windows.exe [--diagnose]");
            Ok(())
        }
        _ => Err(std::io::Error::new(
            std::io::ErrorKind::InvalidInput,
            "use --help for usage",
        )),
    }
}

#[cfg(not(windows))]
fn main() {
    eprintln!("rustdesk-snug-windows requires Windows");
}

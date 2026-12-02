#[cfg(windows)]
mod host;

#[cfg(windows)]
fn main() -> std::io::Result<()> {
    host::run()
}

#[cfg(not(windows))]
fn main() {
    eprintln!("rustdesk-snug-windows requires Windows");
}

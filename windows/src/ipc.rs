use crate::session::{RemoteViewport, SessionSample};
use serde::Deserialize;
use std::io::{self, Read, Write};

const REQUEST: &[u8] = br#"{"t":"SnugViewport","c":null}"#;
const MAX_REPLY: usize = 128;

pub fn request(pipe: &mut (impl Read + Write)) -> io::Result<SessionSample> {
    let length = (REQUEST.len() << 2) as u8;
    let mut message = Vec::with_capacity(REQUEST.len() + 1);
    message.push(length);
    message.extend_from_slice(REQUEST);
    pipe.write_all(&message)?;
    response(pipe)
}

fn response(reader: &mut impl Read) -> io::Result<SessionSample> {
    let mut head = [0; 4];
    reader.read_exact(&mut head[..1])?;
    let size_bytes = usize::from(head[0] & 3) + 1;
    reader.read_exact(&mut head[1..size_bytes])?;
    let len = (u32::from_le_bytes(head) >> 2) as usize;
    if !(1..=MAX_REPLY).contains(&len) {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "invalid RustDesk IPC frame length",
        ));
    }

    let mut payload = [0; MAX_REPLY];
    reader.read_exact(&mut payload[..len])?;
    let reply = serde_json::from_slice::<Reply>(&payload[..len])?;
    Ok(match reply {
        Reply::SnugViewport(None) => SessionSample::Idle,
        Reply::SnugViewport(Some(viewport)) if viewport.session != 0 => {
            SessionSample::Active(viewport)
        }
        Reply::SnugViewport(Some(_)) => {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "invalid RustDesk session number",
            ));
        }
    })
}

#[derive(Deserialize)]
#[serde(tag = "t", content = "c", deny_unknown_fields)]
enum Reply {
    SnugViewport(Option<RemoteViewport>),
}

#[cfg(test)]
mod tests {
    use super::*;

    fn frame(body: &[u8]) -> Vec<u8> {
        let key = if body.len() <= 63 { 0 } else { 1 };
        let mut data = ((body.len() << 2) | key).to_le_bytes()[..=key].to_vec();
        data.extend_from_slice(body);
        data
    }

    #[test]
    fn replies_match_the_versioned_local_request() {
        let idle = frame(br#"{"t":"SnugViewport","c":null}"#);
        assert_eq!(response(&mut idle.as_slice()).unwrap(), SessionSample::Idle);
        let active =
            frame(br#"{"t":"SnugViewport","c":{"session":74,"width":1080,"height":2160}}"#);
        assert_eq!(
            response(&mut active.as_slice()).unwrap(),
            SessionSample::Active(RemoteViewport {
                session: 74,
                width: 1080,
                height: 2160
            }),
        );
    }

    #[test]
    fn rejects_oversize_incomplete_and_incompatible_replies() {
        assert_eq!(
            response(&mut [0xff, 0xff, 0xff, 0xff].as_slice())
                .unwrap_err()
                .kind(),
            io::ErrorKind::InvalidData
        );
        assert_eq!(
            response(&mut [16, b'{'].as_slice()).unwrap_err().kind(),
            io::ErrorKind::UnexpectedEof
        );
        let unrelated = frame(br#"{"t":"VideoConnCount","c":1}"#);
        assert!(response(&mut unrelated.as_slice()).is_err());
    }
}

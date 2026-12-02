use serde::Deserialize;

const MIN_SIDE: u32 = 256;
const MAX_VIEWPORT_SIDE: u32 = 16384;
const MAX_MODE_SIDE: u32 = 3840;
const MAX_MODE_AREA: u64 = 3840 * 2160;

#[derive(Clone, Copy, Debug, Deserialize, Eq, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct Viewport {
    pub width: u32,
    pub height: u32,
}

impl Viewport {
    /// 用控制端画布的比例生成显示器模式，约束单边、总像素和编码尺寸。
    pub fn mode(self) -> Option<Self> {
        let sides = MIN_SIDE..=MAX_VIEWPORT_SIDE;
        if !sides.contains(&self.width) || !sides.contains(&self.height) {
            return None;
        }

        let width = f64::from(self.width);
        let height = f64::from(self.height);
        let max_area = MAX_MODE_AREA as f64;
        let scale = 1.0_f64
            .min(f64::from(MAX_MODE_SIDE) / width.max(height))
            .min((max_area / (width * height)).sqrt());
        let even_pixels = |side: f64| ((side * scale).floor() as u32) & !1;

        let mode = Self {
            width: even_pixels(width),
            height: even_pixels(height),
        };
        (mode.width >= MIN_SIDE && mode.height >= MIN_SIDE).then_some(mode)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn uses_the_canvas_ratio_in_each_orientation() {
        let phone = Viewport {
            width: 1080,
            height: 2340,
        };
        assert_eq!(phone.mode(), Some(phone));
        let landscape = Viewport {
            width: phone.height,
            height: phone.width,
        };
        assert_eq!(landscape.mode(), Some(landscape));
    }

    #[test]
    fn fits_large_controllers_in_the_driver_limits() {
        let desktop = Viewport {
            width: 7680,
            height: 4320,
        };
        assert_eq!(
            desktop.mode(),
            Some(Viewport {
                width: 3840,
                height: 2160
            })
        );
        let square = Viewport {
            width: 4096,
            height: 4096,
        }
        .mode()
        .unwrap();
        assert_eq!(square.width, square.height);
        assert!(u64::from(square.width) * u64::from(square.height) <= MAX_MODE_AREA);
    }

    #[test]
    fn rejects_unusable_or_unbounded_sizes() {
        for invalid in [
            Viewport {
                width: 0,
                height: 2340,
            },
            Viewport {
                width: 255,
                height: 2340,
            },
            Viewport {
                width: u32::MAX,
                height: 2340,
            },
            Viewport {
                width: 256,
                height: 16384,
            },
        ] {
            assert_eq!(invalid.mode(), None);
        }
    }
}

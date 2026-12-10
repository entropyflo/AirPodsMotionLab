# AirPods Motion Lab

A lightweight, local macOS experiment for visualizing head orientation measured by compatible AirPods through Apple's Core Motion framework.

[中文说明](README.zh-CN.md) · [Live demo video (MP4)](docs/demo.mp4) · [Sensor-data replay (MP4)](docs/sensor-replay.mp4) · [MIT License](LICENSE)

[![Recorded AirPods Pro 2 motion session](docs/demo-poster.png)](docs/demo.mp4)

**Live demo:** an 18-second screen recording captured on 10 December 2026 on a Mac mini with AirPods Pro (2nd generation). It shows the live 3D Memoji renderer responding to head movement. The video is H.264/MP4 for broad browser compatibility. It contains no camera or microphone recording. The optional Memoji mode uses Apple system assets already installed on the user’s Mac; no Apple model files or frameworks are distributed here.

A separate [sensor-data replay](docs/sensor-replay.mp4) visualizes a 15-second captured session (704 samples, about 47 Hz average) using the project’s original procedural avatar. It is a replay of recorded sensor data, not a live screen recording.

## Features

- Live head orientation via `CMHeadphoneMotionManager`.
- Original 3D head with orbit, zoom, reset-view controls and optional rotation inversion.
- Relative yaw, pitch and roll, measured sample rate, angular velocity and recent sample age.
- Eight-second angle chart, min/max/span statistics, short-term standard deviation and CSV export.
- Raw Core Motion attitude quaternion, Euler angles, gravity and acceleration.
- Forward calibration and sensor reconnection.
- Optional experimental Apple Memoji renderer using the assets already installed on your Mac.
- No backend account, camera, web CDN, npm dependencies or cloud service.

## Requirements

- A Mac with a macOS SDK supporting `CMHeadphoneMotionManager`.
- Compatible AirPods with headphone motion available to macOS. **Tested on AirPods Pro 2 with an Apple silicon Mac mini running macOS 27.0.** Other macOS versions and devices have not been verified.
- Xcode or the Xcode command line tools. Install with `xcode-select --install` if needed.
- A modern desktop browser. No administrator privileges are required for the build.

## Quick start

```bash
git clone https://github.com/entropyflo/AirPodsMotionLab.git
cd AirPodsMotionLab
./scripts/start.sh
```

1. Connect and wear your AirPods, grant Motion & Fitness access if macOS prompts you, and open <http://127.0.0.1:8765/>.
2. Look straight ahead and click **Calibrate forward**.
3. Slowly turn left/right, look up/down and tilt sideways. Drag the avatar to orbit independently of sensor motion; scroll to zoom, double-click to reset.
4. Hold still for ten seconds, inspect the two-second standard deviation, and check how readings return to baseline.
5. Click **Export CSV** to save measurements locally.

If samples stop, wear the earbuds, check Bluetooth and motion permissions, then click **Reconnect**. If necessary, stop and restart the app. The UI does not invent data when the sensor is unavailable.

Stop the services started from this checkout:

```bash
./scripts/stop.sh
```

Build without starting:

```bash
./scripts/build.sh
```

## Optional: Apple Memoji mode (experimental)

```bash
./scripts/stop.sh
./scripts/start.sh --memoji
```

Choose **Apple Memoji (experimental)** in the 3D panel. The local renderer opens a separate native window and serves rendered frames on port 8766. It uses an installed neutral Memoji with the built-in left/right AirPods accessories. These accessories are not guaranteed to match the physical AirPods Pro 2 model.

**Important:** this mode dynamically calls undocumented/private macOS AvatarKit APIs. It may stop working after a macOS update, and availability varies by system. It is not intended for App Store distribution. The original 3D model uses no private API and remains the default. This repository does not contain or redistribute Apple frameworks, model files, textures, or compiled Apple resources; the optional renderer reads resources already present on the local Mac. Apple assets, marks and frameworks are not covered by the MIT license. Review applicable Apple terms before using or distributing any Apple-rendered content.

## What the numbers mean

| Readout | Interpretation |
| --- | --- |
| Yaw / pitch / roll | Core Motion Euler-angle differences from the calibration reading, with wraparound handling. |
| Quaternion | Raw attitude quaternion from Core Motion; the renderer applies a display-specific coordinate mapping. |
| Sample rate | Actual received samples per second, measured from their timestamps over a recent two-second window. |
| Sample age | Time since the Mac received the latest sample, not end-to-end motion-to-display latency. |
| Angular speed | Magnitude of the three angular-velocity components, in degrees per second. |
| Span / standard deviation | Observed range since reset and recent two-second variation; neither is a certified accuracy rating. |

This is an exploratory orientation lab, not a position tracker or calibrated metrology instrument. It cannot measure centimeter-level head translation. Sensor-fused orientation can drift, and Euler angles become ambiguous near singularities. The displayed angle differences are not a full relative quaternion-to-Euler decomposition. The two renderers use different coordinate mappings; combined-axis motion and display signs require physical validation on your device. The Memoji pitch mapping incorporates an empirical sign correction. Calibration, observed spans and sample rate do not establish the hardware's absolute accuracy or maximum tracking range. A synchronized external reference is needed to measure latency and absolute accuracy.

## Architecture

```text
AirPods motion sensors
        ↓
macOS Core Motion (Swift)
        ↓  HTTP 127.0.0.1:8765/data
HTML / JavaScript dashboard + original 3D model
        ↓  optional local frame requests
AvatarKit renderer (Objective-C, 127.0.0.1:8766)
```

- `src/main.swift`: Core Motion bridge and loopback HTTP server.
- `src/memoji-server.m`: optional native Memoji renderer.
- `web/index.html`: self-contained dashboard and procedural 3D model.
- `scripts/`: build, start, stop, and standalone demo-rendering tools.
- `docs/`: recorded-session visualization and preview.

The bridge keeps a rolling in-memory sample buffer. The browser records up to 30,000 samples for local CSV export. Both services bind to IPv4 loopback only; do not expose them to a network or reverse proxy. They are development tools, not hardened multi-user services. The optional renderer does not access the microphone or camera.

## Reproduce a demo (advanced)

`scripts/render-demo.swift` takes a JSON array of captured Core Motion samples (`seq`, `t`, `q`, `angles`, `gyro`) and renders PNG frames at 24 fps. It uses an original procedural avatar, not Apple's model. A local session may be captured by polling the bridge and collecting unique sample sequence numbers. The original private session JSON is deliberately excluded.

```bash
mkdir -p build
xcrun swiftc -O scripts/render-demo.swift -o build/render-demo
build/render-demo /path/to/your-session.json /tmp/airpods-demo-frames
ffmpeg -framerate 24 -i /tmp/airpods-demo-frames/%04d.png \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart demo.mp4
```

## License and contributions

The original source and documentation are released under the [MIT License](LICENSE). This is an independent experiment, not affiliated with or endorsed by Apple. AirPods, Memoji and macOS are Apple marks. Bug reports and contributions are welcome, especially device compatibility, reference-frame validation and latency measurements.

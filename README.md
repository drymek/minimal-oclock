# Minimal O’Clock

A white, minimal Garmin watch face. Big time, a little blue, and the numbers you actually glance at.

Built in Monkey C for the **Garmin fēnix 7 / quatix 7**, with a round **260 × 260 MIP** display. This is a working development preview. It has been compiled for `fenix7` and exercised in Garmin’s simulator. Physical-device testing is still needed.

[Project page](https://minimal-oclock.dryka.pl/) · [Install](#install) · [Build and test](#build-and-run) · [Data sources](#data-and-fallbacks)

<img src="site/assets/watchface.png" width="260" height="260" alt="Minimal O’Clock design preview with a large 24-hour clock, a blue battery bar, weather and health metrics on a white face">

*Design preview composed from the actual bitmap resources with sample data.*

## The face

- Pure white background, Manrope typography, monochrome icons, and a blue battery bar.
- Large 24-hour time with fixed digit positions. The battery bar is always 203 px wide.
- Full Polish weekday and date on the left, weather on the right, both aligned toward the center.
- Sunrise, sunset, Body Battery, and recovery time in two compact rows.
- Heart rate above a red arc touching the lower edge. The arc covers 50–120 bpm and clamps outside that range. The number shows the actual reading.
- A temporary seconds view with 60 perimeter ticks and a blue progress arc. The clock and battery bar keep their positions.

The date currently uses Polish names. Temperature follows the watch’s °C/°F setting. The layout targets `fenix7` specifically.

## Install

The face is not in the Connect IQ Store yet. Install it by sideloading the release build over USB.

1. Download `MinimalOClock.prg` from the [latest release](https://github.com/drymek/minimal-oclock/releases/latest).
2. Connect the fēnix 7 to a computer with a USB cable. The watch uses MTP. On macOS, open its storage with [OpenMTP](https://openmtp.ganeshrvel.com/).
3. Copy `MinimalOClock.prg` to the `GARMIN/APPS` folder on the watch.
4. Eject and disconnect the watch.
5. Hold **UP** (or touch and hold the face), select **Watch Face**, and choose **Minimal O’Clock**.

To update, replace the file in `GARMIN/APPS` with the newer release. To remove the face, delete the file or remove it from the watch-face list.

## Seconds view

With touch enabled, press and hold the watch face. A recognized `WatchFaceDelegate.onPress` toggles the seconds view. Hold again to leave, or let it return automatically after up to 15 seconds. Entering low-power mode ends it earlier.

Garmin controls the hold threshold. A short tap is unavailable through this delegate on fēnix 7. The rendering and timeout have been exercised through the same toggle in a temporary simulator build. The physical touch gesture still needs a device check. The production app opens in the normal view. [Garmin input API](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/WatchFaceDelegate.html#onPress-instance_function)

## Build and run

Install **Connect IQ SDK 9.3.0**, Java supported by the SDK, and the **fēnix 7 / quatix 7** device profile through Garmin’s SDK Manager. SDK downloads require a Garmin account and acceptance of Garmin’s agreement. The optional VS Code Monkey C extension can verify the installation and generate a developer key. [Garmin SDK](https://developer.garmin.com/connect-iq/sdk/)

Set these paths to your local SDK and private DER signing key, then build from the repository root.

```sh
export CIQ_SDK="/absolute/path/to/connect-iq-sdk"
export CIQ_KEY="/absolute/path/to/developer_key.der"
./tools/build.sh
```

The script produces `bin/MinimalOClock.prg` with strict type checking. Keep the same signing key when building updates. The application ID is preserved from the original Minimal Tech Light project.

Open the simulator, wait for its window, and load the face.

```sh
"$CIQ_SDK/bin/connectiq" &
"$CIQ_SDK/bin/monkeydo" bin/MinimalOClock.prg fenix7
```

In VS Code, open this folder, run **Monkey C: Verify Installation**, then use **Run Without Debugging** from a `.mc` file and select **fēnix 7 / quatix 7**.

To sideload, copy the device build to `GARMIN/APPS` over USB, disconnect the watch, and select **Minimal O’Clock** in the watch-face picker.

## Data and fallbacks

The face refreshes local Garmin data when shown and when the minute changes. Empty metrics display `--` or `--:--`.

| Field | Primary source | Fallback |
| --- | --- | --- |
| Time and date | `Time.now()` and `Gregorian.info()` | Watch’s local time, always formatted as 24-hour time. |
| Watch battery | `System.getSystemStats().battery` | Rounded percentage controls the blue portion of the bar. |
| Heart rate | `COMPLICATION_TYPE_HEART_RATE` | Latest valid `ActivityMonitor` sample within 10 minutes, then `--`. |
| Body Battery | `COMPLICATION_TYPE_BODY_BATTERY` | Latest valid `SensorHistory.getBodyBatteryHistory()` sample within 30 minutes, then `--`. |
| Recovery | `COMPLICATION_TYPE_RECOVERY_TIME`, in minutes | `ActivityMonitor.getInfo().timeToRecovery`, in hours, then `--`. Zero is shown as `0m`. Hours round up. |
| Weather | `Weather.getCurrentConditions()` | Last available Garmin weather. Missing temperature or conditions use placeholders. |
| Sunrise and sunset | Native sunrise/sunset complications | `Weather.getSunrise()` / `getSunset()` at the last weather observation location, then `--:--`. |

Body Battery and recovery complications are defined from API 4.2.0. Availability depends on firmware and recorded data. Both Body Battery paths use Garmin’s measured value. Weather depends on Garmin’s cached observations and synchronization. [Complications](https://developer.garmin.com/connect-iq/api-docs/Toybox/Complications.html) · [Body Battery history](https://developer.garmin.com/connect-iq/api-docs/Toybox/SensorHistory.html#getBodyBatteryHistory-instance_function) · [Recovery](https://developer.garmin.com/connect-iq/api-docs/Toybox/ActivityMonitor/Info.html#timeToRecovery-var) · [Weather](https://developer.garmin.com/connect-iq/api-docs/Toybox/Weather.html)

The manifest declares `ComplicationSubscriber`, `SensorHistory`, and `Positioning`. The code reads local watch data and Garmin’s weather cache. It makes no direct network requests and contains no analytics.

Sleep score and next-alarm time are omitted. The public Connect IQ API available to this target exposes `alarmCount` without individual alarm times. Garmin’s built-in sleep face has additional system access. [Device settings](https://developer.garmin.com/connect-iq/api-docs/Toybox/System/DeviceSettings.html#alarmCount-var)

## Verification

The original implementation passed a strict, warning-free `fenix7` build with SDK 9.3.0. Resource references and all 1,440 daily clock strings were checked for fit. Simulator comparisons confirmed fixed glyph positions and the seconds-mode timeout. The image above is a resource-based design preview.

Before a device release, check the following on an actual fēnix 7.

- Compare Body Battery, recovery, weather, and sunrise/sunset against the watch’s own views after synchronization.
- Hold to open and close seconds mode. Confirm return after 15 seconds or an earlier low-power transition.
- Check midnight, long Polish weekday names, empty data, °F, and the `11:11` / `08:08` digit positions.
- Leave the face running through normal low-power use and observe battery consumption.

## Project layout

```text
source/                 Monkey C app, renderer, data access, and glyph metrics
resources/              Manifest resources, raster icons, and font atlases
assets/fonts/           Manrope source font and its OFL license
tools/                 Local build script and font-atlas generator
site/                   Static GitHub Pages site
.github/workflows/      GitHub Pages deployment
```

The committed font atlases are ready to build. To regenerate them, install the optional Python dependency and run the generator. It uses the bundled Manrope variable font by default.

```sh
python3 -m venv .venv
.venv/bin/pip install -r tools/requirements.txt
.venv/bin/python tools/generate_manrope.py
```

## GitHub Pages and distribution

The Pages workflow publishes `site/` when that directory or the workflow changes on `main`. Enable **Settings → Pages → Source → GitHub Actions**. The project page uses relative asset paths and works at `https://minimal-oclock.dryka.pl/`.

To preview it locally, run `python3 -m http.server 8000 --directory site` and open `http://localhost:8000`.

The site is served at the custom domain `minimal-oclock.dryka.pl`. Its DNS is a Cloudflare `CNAME` record pointing to `drymek.github.io`. Keep the record **DNS only** so that GitHub can issue the HTTPS certificate.

### Releases

The Release workflow builds and publishes a GitHub release when you push a tag that starts with `v`. It attaches the sideloadable `MinimalOClock.prg` and the Connect IQ Store package `MinimalOClock.iq`. `./tools/build.sh --package` builds the same `.iq` locally.

```sh
git tag v1.0.0
git push origin v1.0.0
```

The workflow downloads the SDK and device profile with [connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli). Configure these in **Settings → Secrets and variables → Actions** before the first release.

| Name | Kind | Value |
| --- | --- | --- |
| `GARMIN_USERNAME` | Secret | Garmin account e-mail used for the SDK download. |
| `GARMIN_PASSWORD` | Secret | Garmin account password. The account must not require two-step verification. |
| `CIQ_DEVELOPER_KEY_BASE64` | Secret | Output of `base64 -i developer_key.der`. Use the same key for every release. |
| `CIQ_AGREEMENT_HASH` | Variable | Hash printed by `connect-iq-sdk-manager agreement view` after you read the Garmin SDK agreement. Download the tool from its [releases](https://github.com/lindell/connect-iq-sdk-manager-cli/releases). |

Run the device checks from [Verification](#verification) before you tag a release. For a Connect IQ Store submission, upload the `.iq` file and follow Garmin’s submission process.

## License

Project code, original icons, and website are under the [MIT license](LICENSE). Manrope and its generated atlases remain under [SIL OFL 1.1](resources/fonts/OFL-Manrope.txt). See [third-party notices](THIRD_PARTY_NOTICES.md).

Garmin and fēnix are trademarks of Garmin. This is an independent project.

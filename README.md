# Splash Monitor

A native macOS menu-bar app that watches a running Splash inference server and shows four always-visible indicators: generation speed, reading speed, request activity, and context usage. Each indicator is clickable and opens a small native popover with the value plus an honest explanation of what it means (or why it reads `N/A`).

It never launches, restarts, or configures Splash. It only reads `GET /status` over a reusable connection at ~1 Hz and auto-recovers when the server comes back.

## Requirements

- macOS 13 or later
- Swift toolchain (CommandLineTools is enough; no full Xcode needed)
- Splash serving on `http://127.0.0.1:8000`

## Build

```sh
./build.sh
```

This assembles `Splash Monitor.app`, compiles the sources with `swiftc`, and ad-hoc signs the bundle so it runs without a developer certificate.

## Install

Drag `Splash Monitor.app` into your Applications folder, or run it from anywhere:

```sh
open "Splash Monitor.app"
```

Because the app is an `LSUIElement` accessory, it does not appear in the Dock and never shows a window. Its indicators live in the menu bar.

## Usage

Each of the four menu-bar items opens a popover on click:

- Generation speed — per-request output tokens/sec (delta of `generated_tokens` over elapsed time). `idle` when nothing is generating.
- Reading speed — prompt ingestion rate while a request is prefilling. `idle` when nothing is reading.
- Request activity — active requests and how many are waiting for admission.
- Context usage — prompt tokens used against the server's `maximum_context_tokens`.

If the server is unreachable or not ready, indicators read `N/A` rather than inventing a value.

## Notes

- No machine specs or model configuration are hardcoded; context limits and endpoints come from the server response.
- Reading/generation rates are derived from progress deltas, not from prompt length or request age.
- Connections are reused; polling reconnects automatically after the server restarts.

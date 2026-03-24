# LinkLoom

LinkLoom is a native macOS app written in Swift that can be set as your default browser and prompts you to choose which installed browser should open each incoming web link.

## Features

- Registers as a default browser candidate for `http` and `https`
- Intercepts OS-level web link opens and displays a chooser dialog
- Lists installed browser apps with icons and bundle IDs
- Opens selected links in the chosen browser
- Handles bursts of links with an internal queue
- Includes an in-app action to set LinkLoom as default browser
- Runs as a menu bar utility so no main window appears during link dispatch

## Requirements

- macOS 13.0+
- Xcode 15+
- xcodegen (for regenerating project files from `project.yml`)

Install xcodegen if needed:

```bash
brew install xcodegen
```

## Project Structure

```
LinkLoom/
  Core/
    BrowserDiscoveryService.swift
    BrowserLauncher.swift
    DefaultBrowserService.swift
    URLDispatchCoordinator.swift
  Models/
    BrowserApp.swift
  UI/
    DecisionSheetView.swift
  Info.plist
  LinkLoom.entitlements
  LinkLoomApp.swift
project.yml
LinkLoom.xcodeproj/
```

## Build and Run

1. Generate the Xcode project:

```bash
xcodegen generate
```

2. Open the project:

```bash
open LinkLoom.xcodeproj
```

3. Run the `LinkLoom` scheme in Xcode.

4. Set LinkLoom as default browser using either:
   - LinkLoom menu bar item -> `Set LinkLoom as Default Browser`
   - macOS Settings -> Desktop & Dock -> Default web browser -> `LinkLoom`

## Testing

After LinkLoom is set as default browser, run:

```bash
open "https://apple.com"
open "https://github.com"
```

Expected behavior:

- LinkLoom chooser dialog appears
- First browser option is preselected
- Press `Return` to open immediately, or use arrow keys then `Return`

Queue behavior test:

```bash
open "https://news.ycombinator.com"
open "https://developer.apple.com"
```

The chooser appears once per URL in order.

## Notes

- LinkLoom handles OS-level URL opens routed to the default browser.
- It does not inspect redirect chains inside another browser after handoff.

## GitHub Preparation Checklist

- `README.md` present
- `LICENSE` present (MIT)
- `.gitignore` updated for Xcode user data
- Clean project layout with source grouped under `LinkLoom/`

Suggested initial push commands:

```bash
git init
git add .
git commit -m "Initial commit: LinkLoom macOS browser chooser"
git branch -M main
git remote add origin <your-repo-url>
git push -u origin main
```

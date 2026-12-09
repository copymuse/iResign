# iResign

**iResign** is a native macOS utility for inspecting, (re)signing, customizing, and installing iOS applications onto connected devices.

- Repository: <https://github.com/copymuse/iResign>
- Supported input formats: `.ipa`, `.app`, `.appex`, `.xcarchive`, `.deb` (and `.ipa` / `.deb` URLs)

## Screenshot

![iResign Main Window](docs/screenshot.png)

---

## Key Features

### 1. Persistent IPA Library & Status Tracking
- **Drag & Drop / Multi-File Import**: Drop one or multiple `.ipa`, `.app`, `.appex`, `.xcarchive`, or `.deb` files anywhere onto the window—or click **`+ Import IPA`** in the top bar—to add them to the left-hand IPA library.
- **Signing Status Badges**: Automatically inspects `embedded.mobileprovision` and `_CodeSignature/CodeResources` inside each package without full extraction and marks every entry as:
  - **`Signed`** (green): Valid provisioning profile and sealed `_CodeSignature` present
  - **`Expired`** (orange): Embedded provisioning profile has expired
  - **`Unsigned`** (gray): Missing signature or provisioning profile
- **Search, Filter & Context Actions**: Filter the library by app name, Bundle ID, or filename, switch between **`All` / `Signed` / `Unsigned`**, and right-click any row to **Install to Selected Device**, **Reveal in Finder**, **Refresh Info**, or **Remove from Library**.
- **Automatic Icon Extraction**: Extracts app icons directly from the bundle, including decoding iOS CgBI-crushed PNGs via Xcode's `pngcrush` when available.

### 2. App Metadata Overview & One-Click Device Install
- Selecting any item in the library displays an **App Overview** card with:
  - App Icon, Display Name, and current signing status badge
  - **Bundle ID**, **Version (Build)**, **Minimum iOS**, **File Size**, **Signing Team & Expiration**, **Embedded Profile Name**, **Components count** (`Frameworks` / `PlugIns`), and **File Path**
- **Target Device Bar (`xcrun devicectl`)**: Select a connected iPhone/iPad in the top toolbar and click **`Install to Device`** directly from the overview card (or enable **`Auto-install after signing`** to install immediately after signing finishes).

### 3. Profile-First Signing & Customization
- **Xcode 16–27 Profile Discovery & Auto Fetch**:
  - Scans both modern (`~/Library/Developer/Xcode/UserData/Provisioning Profiles`) and legacy (`~/Library/MobileDevice/Provisioning Profiles`) profile directories and decodes `.mobileprovision` files in-process via `Security.framework`.
  - Automatically extracts the app's `CFBundleIdentifier` and lets you click **`Auto Fetch`** to download or generate a matching development provisioning profile using your signed-in Xcode Apple Developer account (with optional device registration).
- **Automatic Certificate Matching**: Matches Keychain signing certificates by exact SHA-1 fingerprint against the selected profile's `DeveloperCertificates`, places matching certificates first, and flags mismatched certificates.
- **App Customization**: Optionally override **Bundle ID**, **Display Name**, **Short Version**, **Build Version**, custom **Entitlements** plist, **`No get-task-allow`**, and **`Ignore PlugIns folder`**.
- **Frictionless Output & Library Sync**:
  - Clicking **`Sign App`** saves the signed `.ipa` directly into the **same directory** as the source file (named `<AppName>-signed-YYYYMMDD.ipa`, avoiding duplicate `-signed` suffixes), without prompting a save dialog.
  - Immediately adds and selects the newly signed `.ipa` in the left library with a **`Signed`** badge.

### 4. Robust Signing Engine
- Strips extended attributes (`xattr -cr`) before signing to prevent resource-fork / quarantine detritus errors.
- Signs `.framework`, `.appex`, and `.app` bundles properly so `Info.plist` and `_CodeSignature/CodeResources` remain sealed, and verifies the final bundle with `codesign -v --deep --strict`.
- Automatically detects and repairs Mach-O `__LINKEDIT` / `LC_CODE_SIGNATURE` alignment issues (common in tweaks/frameworks injected by TrollFools or `ldid`) when `codesign` reports `internal error in Code Signing subsystem`.

---

## Interface Overview

- **Top Toolbar**: `+ Import IPA` button on the left; `Target Device` dropdown and device refresh button on the right.
- **Left Sidebar (`IPA Library`)**: Search box, `All` / `Signed` / `Unsigned` segmented filter, app list with icons and status badges.
- **Right Workspace**:
  - **App Overview Card**: Metadata grid + `Install to Device`, `Reveal`, `Refresh`, and `Remove` actions.
  - **Signing Configuration & Customization Card**: Profile/certificate/entitlements selection, metadata overrides, signing options, and the full-width **`Sign App`** button.
- **Bottom Status Bar**: Live signing/installation progress (click to reveal the output file in Finder).

---

## Requirements & Usage

- macOS with **Xcode** installed (tested through Xcode 27 / macOS 27).
- At least one valid Apple signing certificate in your Keychain (and a matching provisioning profile, or an Xcode-signed-in Apple Developer account for **Auto Fetch**).

### Quick Start
1. Launch **iResign** and drag `.ipa` / `.app` / `.xcarchive` files into the window (or click **`+ Import IPA`**).
2. Review the app's metadata and current **`Signed` / `Unsigned` / `Expired`** status in the overview card.
3. Choose a **Profile** (or click **`Auto Fetch`**) and verify the auto-matched **Certificate**.
4. Optionally customize Bundle ID, Display Name, Version, or flags, then click **`Sign App`**.
5. Once signed, the new `-signed-YYYYMMDD.ipa` is saved alongside the source file and added to the library—select your iPhone/iPad in **`Target Device`** and click **`Install to Device`**.

### Building a DMG Package
```bash
./scripts/package-dmg.sh
```
The packaged `iResign-<version>.dmg` will be created in `build/`.

---

## Thanks To

- [DanTheMan827/ios-app-signer](https://github.com/DanTheMan827/ios-app-signer) The basic process was gleaned from the source code of this project.

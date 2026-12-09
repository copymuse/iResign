---
name: "iResign macOS Design System"
description: "A crisp, native macOS Liquid Glass developer utility design system anchored by sky-to-cobalt blue, clean tonal layering, and technical precision."
---

## Overview

The **iResign** design system embodies the clarity, precision, and quiet confidence of a modern native macOS developer utility. Inspired by the sky-to-cobalt Liquid Glass aesthetic of the iResign app icon, the interface pairs a light, airy cool-slate workspace canvas with crisp elevated white inspector cards, subtle translucent window chrome, and unmistakable cobalt-blue primary actions.

Built for iOS engineers and release managers who inspect, re-sign, customize, and deploy `.ipa` packages daily, every surface prioritizes scannable hierarchy, tabular metadata alignment, and frictionless keyboard-and-mouse workflows without visual noise.

## Colors

The palette derives from the iResign icon's vibrant cobalt-to-sky blue (`#0066EE`), balanced by cool-neutral surfaces and an accessible emerald-green status role for `Signed` verification states.

- **Primary & Primary Container:** Cobalt blue (`#004FBD` / `#0066EE`) anchors primary actions such as **Sign App** and active segmented tabs.
- **Tonal Surfaces:** Pure white (`#FFFFFF`) inspector cards sit above soft cool-tinted macOS sidebar and window backgrounds (`#F2F3FE` and `#FAF8FF`), creating depth through surface contrast rather than heavy borders.
- **Status Roles:** Emerald green (`success` / `success-container`) communicates verified `Signed` state; neutral surface-variant pills communicate `Unsigned` state; crimson (`error`) is reserved for destructive or failed validation states.

```yaml
colors:
  success: "#137333"
  on-success: "#FFFFFF"
  success-container: "#E6F4EA"
  on-success-container: "#0D652D"
  light:
    primary: "#004FBD"
    on-primary: "#FFFFFF"
    primary-container: "#0066EE"
    on-primary-container: "#F0F2FF"
    secondary: "#455D96"
    on-secondary: "#FFFFFF"
    secondary-container: "#A5BDFD"
    on-secondary-container: "#324B83"
    tertiary: "#9A3300"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#C24403"
    on-tertiary-container: "#FFEFEA"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#FAF8FF"
    on-background: "#191B23"
    surface: "#FAF8FF"
    surface-dim: "#D8D9E5"
    surface-bright: "#FAF8FF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F2F3FE"
    surface-container: "#ECEDF9"
    surface-container-high: "#E6E7F3"
    surface-container-highest: "#E1E2ED"
    on-surface: "#191B23"
    surface-variant: "#DEE2F4"
    on-surface-variant: "#424655"
    outline: "#727786"
    outline-variant: "#C2C6D7"
    inverse-surface: "#2E3039"
    inverse-on-surface: "#EFF0FC"
    inverse-primary: "#B1C5FF"
  dark:
    primary: "#B1C5FF"
    on-primary: "#002C70"
    primary-container: "#0066EE"
    on-primary-container: "#F0F2FF"
    secondary: "#B1C5FF"
    on-secondary: "#112E65"
    secondary-container: "#2C457D"
    on-secondary-container: "#9CB4F3"
    tertiary: "#FFB59A"
    on-tertiary: "#5B1B00"
    tertiary-container: "#C24403"
    on-tertiary-container: "#FFEFEA"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#10131B"
    on-background: "#E1E2ED"
    surface: "#10131B"
    surface-dim: "#10131B"
    surface-bright: "#363942"
    surface-container-lowest: "#0B0E16"
    surface-container-low: "#191B23"
    surface-container: "#1D1F28"
    surface-container-high: "#272A32"
    surface-container-highest: "#32343D"
    on-surface: "#E1E2ED"
    surface-variant: "#424655"
    on-surface-variant: "#C2C6D7"
    outline: "#8C90A0"
    outline-variant: "#424655"
    inverse-surface: "#E1E2ED"
    inverse-on-surface: "#2E3039"
    inverse-primary: "#0057CD"
```

## Typography

The typography system uses **Apple native San Francisco system fonts** (`-apple-system`, `SF Pro Display`, `SF Pro Text`) for all macOS window titles, inspector headers, and form controls, paired with **SF Mono** (`ui-monospace`, `Menlo`) and `tabular-nums` for Bundle IDs, Team IDs, file paths, and version numbers. (`Inter` and `JetBrains Mono` are loaded as web fallbacks when previewed outside macOS.)

```yaml
typography:
  headline-lg:
    fontFamily: "Inter"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Inter"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: -0.15px
  title-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  body-md:
    fontFamily: "Inter"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 19px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Inter"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.1px
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 17px
    letterSpacing: 0px
```

## Layout & Spacing

The desktop workspace uses a classic macOS two-pane split view inside a unified window frame (`min-h-screen`): a fixed `300px` left **IPA Library** sidebar (`surface-container-low`) and a fluid right inspector & configuration pane (`surface`) capped for comfortable reading. All spacing follows a strict `4px` / `8px` grid.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 20px
  page-margin: 24px
```

## Elevation & Depth

Hierarchy relies on **tonal surface stepping** paired with crisp `1px` `outline-variant` hairlines (`opacity-50`) and ultra-soft tinted ambient shadows on elevated cards and primary action buttons. Window toolbars and floating headers use subtle translucent surface layering without heavy drop shadows.

## Shapes

Rounded corners echo the macOS squircle geometry of the iResign icon. Window cards use `12px` (`md`), form inputs and secondary buttons use `8px` (`DEFAULT`), status pills use `9999px` (`full`), and app icon thumbnails use `10px`–`12px` squircle rounding.

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 22px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel immediate and native to macOS: button presses, sidebar row selections, and segmented tab switches resolve in `120ms` (`ease-out`), while inspector panel updates and status transitions settle in `200ms`. Only `transform`, `opacity`, and color properties animate.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

Copy is concise, technical, and action-oriented in sentence or title case matching macOS conventions. Labels use exact iOS signing terminology (`Bundle ID`, `Provisioning Profile`, `Entitlements`, `Certificate`, `CFBundleVersion`) and verb-first actions (`Import IPA`, `Install to Device`, `Auto Fetch`, `Sign App`). Status messages stay brief and informative (`Ready`, `Signed · Team 828X93TEWN`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`

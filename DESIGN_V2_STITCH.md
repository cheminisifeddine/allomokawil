---
name: الو مقاول
colors:
  surface: '#f7f9fb'
  surface-dim: '#d8dadc'
  surface-bright: '#f7f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#eceef0'
  surface-container-high: '#e6e8ea'
  surface-container-highest: '#e0e3e5'
  on-surface: '#191c1e'
  on-surface-variant: '#45464d'
  inverse-surface: '#2d3133'
  inverse-on-surface: '#eff1f3'
  outline: '#76777d'
  outline-variant: '#c6c6cd'
  surface-tint: '#565e74'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#131b2e'
  on-primary-container: '#7c839b'
  inverse-primary: '#bec6e0'
  secondary: '#904d00'
  on-secondary: '#ffffff'
  secondary-container: '#fe932c'
  on-secondary-container: '#663500'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#271901'
  on-tertiary-container: '#98805d'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dae2fd'
  primary-fixed-dim: '#bec6e0'
  on-primary-fixed: '#131b2e'
  on-primary-fixed-variant: '#3f465c'
  secondary-fixed: '#ffdcc3'
  secondary-fixed-dim: '#ffb77d'
  on-secondary-fixed: '#2f1500'
  on-secondary-fixed-variant: '#6e3900'
  tertiary-fixed: '#fcdeb5'
  tertiary-fixed-dim: '#dec29a'
  on-tertiary-fixed: '#271901'
  on-tertiary-fixed-variant: '#574425'
  background: '#f7f9fb'
  on-background: '#191c1e'
  surface-variant: '#e0e3e5'
typography:
  display-lg:
    fontFamily: Cairo
    fontSize: 36px
    fontWeight: '700'
    lineHeight: 48px
  headline-lg:
    fontFamily: Cairo
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 44px
  headline-lg-mobile:
    fontFamily: Cairo
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 36px
  headline-md:
    fontFamily: Cairo
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 32px
  headline-sm:
    fontFamily: Cairo
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 28px
  title-lg:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 26px
  title-md:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 26px
  body-md:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 22px
  body-sm:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 20px
  label-lg:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  label-md:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 18px
  label-sm:
    fontFamily: IBM Plex Sans Arabic
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 16px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1.25rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

This design system powers **الو مقاول (Allo Moqawel)**, an Arabic-first (`dir="rtl"`) mobile marketplace connecting homeowners and businesses in Algeria with vetted construction contractors and skilled tradespeople.

- **Brand Personality:** Trustworthy, direct, dependable, and utilitarian. It eliminates friction and ambiguity in a traditionally fragmented market.
- **Target Audience:** Algerian homeowners, property managers, and contractors using mobile devices on the go, often in bright outdoor environments.
- **Emotional Response:** Immediate clarity, confidence, and calm efficiency.
- **Design Style:** **Minimalism** paired with **Corporate / Modern** precision—inspired by the brutal clarity of Uber, Careem, and Airbnb. Every screen prioritizes scannable hierarchy, generous whitespace, high-contrast typography, and zero decorative clutter, noisy gradients, or filler copy.
- **RTL & Ergonomics:** Built natively for right-to-left (`dir="rtl"`) reading and navigation, with 48px minimum thumb-friendly tap targets throughout.

## Colors

The palette is strictly restrained to maximize contrast, outdoor legibility, and visual calm:

- **Primary (`#0F172A` — Deep Slate Navy):** Used for primary text, headlines, strong primary action buttons, and active navigation states.
- **Secondary / Accent (`#D97706` / `#F59E0B` — Warm Construction Amber):** Used sparingly as a subtle accent for verified badges, active progress indicators, ratings, and key status highlights. Avoid large amber fills.
- **Canvas & Cards (`#FFFFFF` — Pure White):** Default background for primary screens, cards, and modals.
- **Secondary Surface (`#F8FAFC` — Soft Warm Gray):** Used for grouped list backgrounds, input fills, and subtle section separation.
- **Borders & Dividers (`#E2E8F0`):** Crisp 1px hairline borders for cards, inputs, and list dividers.
- **Color Rules:** Zero gradients, zero neon tones, and strict adherence to high-contrast pairings.

## Typography

The type system pairs **Cairo** for geometric, authoritative Arabic headlines with **IBM Plex Sans Arabic** for crisp, highly legible body copy and UI labels.

- **RTL Alignment:** All text defaults to right-aligned (`text-align: right`) within `dir="rtl"` containers.
- **Line Height:** Generous line heights accommodate Arabic ascenders, descenders, and diacritics without crowding.
- **Scale & Responsiveness:** Use `headline-lg-mobile` (`26px`) on mobile viewports (`< 640px`) instead of `headline-lg` (`32px`) or `display-lg` (`36px`) to prevent wrapping issues on narrow screens.
- **Contrast:** Primary text uses `#0F172A` on `#FFFFFF` or `#F8FAFC`. Secondary/muted metadata uses `#475569` (Slate 600) while maintaining WCAG AA contrast.

## Layout & Spacing

This design system uses a **fluid grid** tailored for mobile-first RTL interfaces, prioritizing generous whitespace and effortless thumb reach.

- **Mobile (`< 640px`):** 4-column fluid grid with `1rem` (`16px`) gutters and `1.25rem` (`20px`) outer screen margins. Single-column vertical stacking for cards and forms.
- **Tablet (`640px – 1023px`):** 8-column fluid grid with `1rem` (`16px`) gutters and `1.5rem` (`24px`) margins. Contractor cards and service grids reflow into 2 columns.
- **Desktop (`>= 1024px`):** 12-column fluid grid capped at `1200px` max-width, with `1.5rem` (`24px`) gutters and `2rem` (`32px`) margins.
- **Spacing Rhythm:** Use `space-sm` (`0.5rem`) for tight icon-to-label gaps, `space-md` (`1rem`) for internal card padding and list item gaps, and `space-lg` (`1.5rem`) to `space-xl` (`2rem`) between major screen sections.

## Elevation & Depth

Hierarchy is communicated through **low-contrast outlines** and **tonal layers**, avoiding heavy drop shadows or glassmorphic blurs.

- **Tonal Layers:** Place `#FFFFFF` cards and bottom sheets over `#F8FAFC` secondary surfaces to create immediate, clean separation.
- **Low-Contrast Outlines:** Use `1px solid #E2E8F0` borders on cards, input fields, and secondary buttons to define boundaries with crisp precision.
- **Floating Elements:** Sticky bottom action bars and floating modals may use a minimal, diffused shadow (`0 4px 16px rgba(15, 23, 42, 0.08)`) paired with a `1px solid #E2E8F0` border to separate them from scrolling content beneath.

## Shapes

The shape language is **Rounded** (`roundedness: 2`), balancing modern mobile approachability with structural clarity.

- **Base (`0.5rem` / `8px`):** Applied to input fields, chips, and standard buttons.
- **Large (`1rem` / `16px`):** Applied to contractor cards, service category tiles, and alert banners.
- **Extra-Large (`1.5rem` / `24px`):** Applied to bottom sheets, modals, and full-width hero containers.

## Components

All interactive components enforce a **48px minimum tap target height** and native `dir="rtl"` mirroring.

- **Buttons:**
  - *Primary:* Solid `#0F172A` background, `#FFFFFF` text (`label-lg`), `48px` min-height, `0.5rem` radius.
  - *Secondary:* `#FFFFFF` background, `1px solid #E2E8F0` border, `#0F172A` text, `48px` min-height.
  - *Accent / Subtle:* Used sparingly for high-priority status actions; `#D97706` text or subtle `#FEF3C7` tint with `#D97706` border.
- **Chips (Service Categories & Filters):** `36px`–`40px` height (with `48px` hit area), `#F8FAFC` fill with `#E2E8F0` border when inactive; `#0F172A` fill with `#FFFFFF` text when selected.
- **Input Fields:** `48px` height, `#F8FAFC` or `#FFFFFF` fill, `1px solid #E2E8F0` border, `0.5rem` radius. Right-aligned Arabic placeholder and input text, with `#0F172A` focus ring.
- **Lists:** Clean `#FFFFFF` rows separated by `1px solid #E2E8F0` dividers, `1rem` vertical/horizontal padding, leading icon on the right, and chevron mirrored for RTL on the left.
- **Checkboxes & Radio Buttons:** `24px` visual control inside a `48px` tap target. Active state uses `#0F172A` fill with `#FFFFFF` checkmark.
- **Cards (Contractor & Job Cards):** `#FFFFFF` surface, `1px solid #E2E8F0` border, `1rem` radius, `1rem` internal padding. Display contractor name (`title-md`), trade/wilaya (`body-sm`), and a subtle `#D97706` star rating/verified badge—zero clutter.
- **Bottom Navigation Bar:** Fixed `#FFFFFF` bar with `1px solid #E2E8F0` top border, `64px` height, `#0F172A` active icon/label, and `#64748B` inactive items.
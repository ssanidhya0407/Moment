# Moment — Voice Journaling that feels magical

Capture what matters in seconds. Speak your thoughts, watch them come alive with fluid visuals, smart transcription, and meaningful titles. A polished, all‑dark iOS experience designed to feel premium from first tap to timeline.

<p align="center">
  <img src= "https://github.com/user-attachments/assets/f5b90b00-30b8-4982-9efc-79da0421760d" alt="Aura capture preview" width="260"/>
  <img src="https://github.com/user-attachments/assets/6b922273-f9a4-4ed9-9884-6a24ed35fca6" alt="Timeline preview" width="260"/>
  <img src="https://github.com/user-attachments/assets/b993be2a-5286-4aa2-ae81-9a20bfdd373e" alt="Entry detail preview" width="260"/>
</p>

<p align="center">
  <a href="#"><img alt="Platform" src="https://img.shields.io/badge/platform-iOS_16+-blueviolet"></a>
  <a href="#"><img alt="Swift" src="https://img.shields.io/badge/Swift-5.9+-F05138"></a>
  <a href="#"><img alt="Xcode" src="https://img.shields.io/badge/Xcode-15+-147EFB"></a>
  <a href="#"><img alt="License" src="https://img.shields.io/badge/license-TBD-lightgrey"></a>
</p>

---

## Highlights

- One‑tap capture with an animated Aura that reacts to your voice
- Live on‑device transcription (Speech + AVFoundation)
- Smart auto‑stop on natural pauses with a subtle “Wrapping up…” handoff
- ML‑first title generation with heuristic fallback
- A refined dark UI: premium onboarding, delightful timeline, elegant entry detail
- Instant save → timeline refresh with subtle celebration confetti
- Fast search, copy/share actions, and context menus (delete, share, copy)

---

## The Flow (Example)

1) Open the app: inviting animation prompts you to record  
2) Tap anywhere to start, speak freely  
3) Pause naturally → auto “Wrapping up…” and finalize  
4) See your transcription with a generated title (e.g., “Breakthrough After Stepping Back”)  
5) Tap Save → a tasteful celebration plays  
6) The new moment appears at the top of your timeline

---

## Architecture

```
Moment (iOS App)
├─ Capture
│  ├─ VoiceCaptureViewController      // State machine: idle → recording → finishing → review
│  ├─ VoiceProcessor (AVAudioRecorder)// Metering, silence detection, events to VC
│  └─ TranscriptionManager            // Apple Speech: partial + final text
│
├─ Intelligence
│  └─ TitleGenerator                  // ML-first with heuristic fallback (NaturalLanguage)
│
├─ Timeline
│  ├─ TimelineViewController          // Compositional 2-column layout, diffable datasource
│  └─ TimelineCell                    // Blurred, elevated content cards
│
├─ Detail
│  └─ EntryDetailViewController       // Blur card, share/copy toolbar, celebration on open
│
├─ Onboarding
│  └─ OnboardingViewController        // Dark, playful blobs, paging cards, CTA
│
├─ Design
│  ├─ AuraView                        // Reactive animated layer
│  └─ PastelBackgroundView            // Soft blobs background
│
├─ Data
│  ├─ FirebaseManager                 // saveEntry(_:), fetch, delete (Firestore or RTDB)
│  └─ JournalEntry                    // id, title, content, timestamp (Hashable)
│
└─ Events
   └─ Notification.Name.NewEntrySaved // capture → timeline refresh + celebration
```

### Capture State Machine

```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> recording: tap
    recording --> finishing: silenceDetected | stopTapped
    finishing --> review: transcription.final | timeout
    review --> idle: save | discard | close
```

---

## Setup

### Requirements
- macOS Ventura/Sonoma, Xcode 15+
- iOS 16+ target
- Swift 5.9+
- Internet optional (only needed if you enable Remote Title API)

### 1) Clone & Open
- Open the Xcode project/workspace
- Select an iOS 16+ simulator or your device

### 2) Permissions (Info.plist)

Add these keys with friendly copy:

- `NSMicrophoneUsageDescription`
- `NSSpeechRecognitionUsageDescription`

Optional (for remote title ML):
- `TitleAPIEndpoint` (String) — e.g. `https://your-api.example.com/generate-title`
- `TitleAPIToken` (String) — optional Bearer token

### 3) Firebase (optional but used by default)
- Create a Firebase iOS project
- Add your app bundle ID
- Download `GoogleService-Info.plist` and add it to the Xcode project
- Add Firebase via Swift Package Manager (Firestore / Realtime Database per your `FirebaseManager`)

### 4) Build & Run
- Run on device for the best mic/transcription experience
- On first launch, accept microphone and speech permissions

---

## Title Generation (ML‑first, graceful fallback)

- `TitleGenerator.generateTitleAsync(...)` tries:
  1) CoreML (placeholder hook for your local model)
  2) Remote API (if `TitleAPIEndpoint` is configured)
  3) Heuristic fallback within 1.2s

- Heuristic composer produces readable, short, sentence‑like titles:
  - Event + cause: “Breakthrough After Stepping Back”
  - Event alone: “Insight”
  - Fragment stylization or keywords otherwise

Remote API contract:
```json
POST /generate-title
{ "text": "Long day, but finally cracked that bug..." }

200 OK
{ "title": "Breakthrough After Stepping Back" }
```

---

## Interactions & Delight

- Auto‑stop: `VoiceProcessor` meters audio; when silence persists, it signals VC to finish
- “Wrapping up…”: subtle spinner below live transcript while finalizing
- Save celebration: tasteful sparkles above the Save button
- Timeline celebration: a thin sparkle line under the header when a new entry appears
- Context menu on cards: Delete / Share / Copy
- Search overlay: quick filter across titles and content

---

## Theming & Design

- Fully dark UI across onboarding, capture, timeline, and detail
- Motion that respects content: spring animations, depth, blur, glow
- On-brand accent via `Constants.accentColor`

---

## Project Structure (example)

```
/Moment
  /Capture
    VoiceCaptureViewController.swift
    VoiceProcessor.swift
    TranscriptionManager.swift
  /Timeline
    TimelineViewController.swift
    TimelineCell.swift
  /Detail
    EntryDetailViewController.swift
  /Onboarding
    OnboardingViewController.swift
  /Design
    AuraView.swift
    PastelBackgroundView.swift
  /Data
    FirebaseManager.swift
    JournalEntry.swift
  /Intelligence
    TitleGenerator.swift
  /Support
    Notification+Names.swift
    Constants.swift
  /docs
    /preview  (gif/png for README)
```

---

## Configuration & Tuning

- Auto‑stop sensitivity (in `VoiceProcessor`)
  - `silenceThresholdDB` (default −50 dB)
  - `silenceDuration` (default 2.0 s)
- Finishing safety timeout (in `VoiceCaptureViewController`)
  - Force `.review` if final text is late (default 3.0 s)
- Title deadline
  - `TitleGenerator.generateTitleAsync(..., timeout: 1.2)`

---

## Troubleshooting

- “System gesture gate timed out” (Simulator)
  - Usually harmless. Re-run or use a physical device.
- “Failed to prepare AudioConverterService: −302”
  - Stop and re-run; ensure the simulator has mic input enabled
  - Try a real device for clean audio session behavior
- No Save/Discard on first run
  - Confirm mic & speech permissions granted
  - Check finishing timeout is active (should force review within ~3s)
- Titles feel generic
  - Configure `TitleAPIEndpoint` for Remote ML
  - Extend `detectEventNoun` / `detectCausePhrase` maps in `TitleGenerator`

---

## Accessibility

- Large Dynamic Type supported on labels in detail and timeline cells
- High contrast against dark backgrounds
- Haptics for key interactions (tap, save, delete confirmation)

---

## Roadmap

- Widgets (Glance recent moment)
- App Shortcuts & Siri intents
- iCloud sync (optional path)
- On‑device CoreML title model
- Export / backup

---

## Contributing

1. Fork & create a feature branch
2. Keep UI changes cohesive and accessible (dark mode first)
3. Add GIF/PNG to `docs/preview` if you change visuals
4. Open a PR describing the UX change and rationale

---

## License

TBD. Until defined, treat this as closed-source for evaluation only. If you plan to reuse or publish, please add a proper license and review third-party service terms (Firebase, remote ML).

---

## Credits

Built with UIKit, AVFoundation, Speech, NaturalLanguage, CoreHaptics, and a lot of care for tiny details.

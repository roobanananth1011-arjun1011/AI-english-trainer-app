# Kavya AI Partner — Real-Time English Speaking Coach

Flutter application built to match the **Kavya AI Partner** product specification: native bidirectional speech-to-speech calling powered by `gemini_live` (`gemini-3.8-live`), `record` (16 kHz mono PCM16 capture), `flutter_soloud` (24 kHz mono PCM16 streaming playback with instant barge-in buffer clearing), `flutter_bloc` (`VoiceCallBloc`), and optional Firebase Cloud Firestore sync with seamless local fallback.

## Screens Included

1. **Home & Scenarios Dashboard** — Personalized greeting, daily streak badge, hero `"Talk to Kavya"` launcher with live online indicator & daily speaking goal progress bar, and the 2-column scenario matrix (`Daily Routine`, `HR Interview`, `Office Calls`, `Everyday Chat`).
2. **Live Voice Practice & Correction** — Full-screen call screen with `Tamil + EN` bilingual toggle (live mid-call context update), Kavya waveform avatar driven by PCM RMS audio levels, `You said:` bubble, emerald `Better Way` + `Tamil Tip` card, Kavya reply bubble with inline replay bar, contextual hint chip, barge-in interruption, and call-end summary sheet.
3. **My Progress & "My Mistakes" Review** — Stat overview cards (`Speaking Time`, `Daily Streak`, `Mistakes Fixed`), interactive Mon–Sun `Weekly Speaking` bar chart, category filter chips (`All`, `Tenses`, `Prepositions`, `Vocabulary`), and mistake revision cards with struck-through phrasing, `Replay`, and `Practice Again`.
4. **Practice Library & Profile Settings** — Browse all scenarios by difficulty, configure your `GEMINI_API_KEY`, select live model (`gemini-3.8-live`), voice persona (`Kore`, `Aoede`, `Leda`, `Zephyr`, `Puck`), audio DSP options, and daily speaking goal.

## Running the App

### 1. Out-of-the-box Interactive Preview
Without any API key or Firebase setup, the app runs immediately in interactive preview mode so you can test all screens, sample phrasing, `Better Way` + `Tamil Tip` cards, barge-in interruption, replay, and local persistence:

```bash
flutter pub get
flutter run
```

### 2. Enable Real-Time Gemini Live Voice (`gemini-3.8-live`)
Provide a Gemini API key either at launch:

```bash
flutter run --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY
```

or paste it directly inside the **Profile** tab → **Gemini Live Voice Engine**.

> **Security note:** For production releases, mint short-lived ephemeral tokens on a backend service rather than shipping a raw API key in the client binary.

### 3. Enable Firebase Cloud Firestore Sync (Optional)
Run FlutterFire CLI to connect your Firebase project:

```bash
flutterfire configure
```

Once Firebase is initialized (`Firebase.apps.isNotEmpty`), `FirestoreProgressRepository` automatically mirrors speaking sessions, daily streaks, weekly minutes, and mistake records to Cloud Firestore under `users/{userId}`.

## Verification

```bash
flutter analyze
flutter test
```

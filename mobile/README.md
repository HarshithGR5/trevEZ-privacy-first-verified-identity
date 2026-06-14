# ForeignAgent — Mobile app (Flutter)

One app, **two modes**: **Traveler** (scan → prove → earn TRST) and **Vendor**
(request a ZK verification, accept a guest with **0 data held**). Wired to the
live FastAPI backend + Base Sepolia contracts. Material-3 "trust vault" UI with
the **"0 bytes shared"** hero moment.

## What's inside
```
lib/
  main.dart                  app + theme + restore session
  config.dart                backend URL (editable in-app)
  theme/app_theme.dart       Material 3 dark "trust vault" (teal/gold/indigo)
  api/                       REST client + models
  state/app_state.dart       session + wallet (provider)
  services/
    zk_service.dart          on-device ZK proof (snarkjs-ready interface)
    ai_assistant.dart        on-device grounded RAG + refusal
  widgets/                   0-bytes hero, consent card, TRST balance, badges
  screens/
    role_select, auth
    traveler/  wallet · scan · consent+prove · assistant · offline
    vendor/    create-request (QR) · rewards/leaderboard
```

---

## 1. Install Flutter (one time)
1. Flutter SDK → https://docs.flutter.dev/get-started/install/windows (extract to
   `C:\flutter`, add `C:\flutter\bin` to PATH).
2. Android Studio → installs the Android SDK + device drivers.
3. `flutter doctor` until Flutter + Android toolchain are green.

## 2. Generate platform folders + dependencies
This repo ships `lib/` + `pubspec.yaml`. Generate the Android scaffolding
**without** clobbering them (`flutter create` won't overwrite existing files):
```bash
cd mobile
flutter create --platforms=android --project-name foreignagent .
flutter pub get
flutter analyze            # optional: should report no issues
```
> If you also want iOS, add `,ios` to `--platforms`. If `flutter create` ever
> changes `pubspec.yaml`, restore this repo's version (it pins the right deps).

### Add the camera permission (for the QR scanner)
In `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (above
`<application>`), add:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.INTERNET"/>
```
mobile_scanner needs `minSdkVersion` ≥ 21 (Flutter's default is already higher).

---

## 3. Host it on the iQOO phone

The backend runs on your **laptop**; the phone talks to it over Wi-Fi.

1. **Same Wi-Fi** for laptop + iQOO.
2. **Run the backend bound to all interfaces** so the phone can reach it:
   ```bash
   cd backend
   .venv\Scripts\python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
   ```
3. **Find your laptop's LAN IP**: `ipconfig` → IPv4 Address (e.g. `192.168.1.7`).
4. On the iQOO: **Developer options → USB debugging ON**, plug into the laptop.
5. Confirm the device is seen: `flutter devices`.
6. Launch:
   ```bash
   flutter run            # picks the iQOO; for release: flutter run --release
   ```
7. In the app: tap **⚙ (Backend settings)** on the first screen and set
   `http://<laptop-ip>:8000` (e.g. `http://192.168.1.7:8000`). Save.

> **Two-phone demo:** install on both. Phone A → **Vendor** mode generates the
> proof-request QR; Phone B → **Traveler** mode scans it. Both point at the same
> laptop IP. To build a shareable APK: `flutter build apk --release` →
> `build/app/outputs/flutter-apk/app-release.apk`.

**Emulator instead of a phone?** Use `http://10.0.2.2:8000` (the emulator's alias
for the host laptop) as the backend URL.

---

## 4. The demo flow (≈90s)
1. Phone A (Vendor) → *Verify* tab → pick claims → **Generate proof-request QR**.
2. Phone B (Traveler) → *Scan* → consent card shows what's disclosed vs withheld →
   **Prove & share 0 bytes** → ZK proof generated on-device → **"✅ Verified — 0
   bytes shared"** + **+10 TRST** + badge. Real on-chain tx on Base Sepolia.
3. Vendor screen flips to **"Guest verified · 0 bytes received."**
4. *Assistant* tab → ask a local-law question → **✓ Verified: source**; ask
   something unknown → it **refuses**.
5. *Offline* tab → airplane mode → **Verify offline** against cached signed state.

---

## 5. On-device AI — what we used and why (iQOO rubric)

The rubric rewards **on-device** + **AI-native** + **real Indian user**. We use a
**layered stack — the lightest tool per job** (keeps RAM low on a loaner phone):

| Job | Tech | Why |
|---|---|---|
| **Scan vendor QR** | **Google ML Kit Barcode** (via `mobile_scanner`) | On-device, instant, offline. *(live in this app)* |
| **Read ID during KYC** | **ML Kit Text Recognition** | OCR on-device → raw passport never leaves the phone. |
| **Translate menus/signs** | **ML Kit Translation** (offline) | Lightweight; no LLM RAM cost. |
| **Local-rules assistant** | **Gemma 3n (E2B/E4B)** via **MediaPipe LLM Inference / LiteRT** (`flutter_gemma`) | Built for phones, runs on the iQOO **GPU/NPU**, multilingual, pre-downloaded at check-in. Swap-in: **Sarvam-1 (2B Indic)** via MLC for stronger vernacular. |
| **Vernacular voice** | **AI4Bharat IndicConformer (ASR)** + **Indic-TTS** + **IndicTrans2** | Best-in-class for Indian languages. |

**"AI with receipts" (the differentiator):** the assistant ([ai_assistant.dart](lib/services/ai_assistant.dart))
does **real on-device retrieval** over **Ed25519-signed** facts (the backend only
serves facts whose signature verified), enforces a **grounding threshold**, and
**refuses** rather than hallucinate local-law guidance — showing a **✓ Verified:
source** chip. The retrieval + refusal logic runs fully on-device today; Gemma 3n
plugs into the single phrasing seam without changing anything else.

**On-device ZK:** [zk_service.dart](lib/services/zk_service.dart) generates the
proof envelope on the phone (snarkjs/rapidsnark-ready). The birth date never
leaves the device — the verifier learns only the `over18` boolean.

# Gesture Battle — StonePaper

> **AI-Powered Rock Paper Scissors** — A production-quality Flutter mobile application where the player uses their device camera and real hand gestures to battle an AI opponent in real time.

---

## Project Identity

| Field | Value |
|---|---|
| **App Name** | Gesture Battle |
| **Package Name** | `stone_paper` |
| **Codebase Directory** | `StonePaper/` |
| **Flutter SDK** | `^3.9.2` (stable, 3.35.4 used in dev) |
| **Dart SDK** | `^3.9.2` |
| **Version** | `1.0.0+1` |
| **Platform** | Android, iOS, Web (Chrome dev target) |

---

## What This App Does

Gesture Battle is a real-time AI Rock Paper Scissors game:

1. The player opens the app.
2. The **Splash Screen** plays an animated brand intro.
3. The **Onboarding Screen** introduces the game with a "Get Started" CTA.
4. The **Home Screen** is the main dashboard — it shows mock game statistics and two actions: **Play Game** and **How to Play**.
5. Tapping **Play Game** navigates to the **Game Screen** where the player holds up their hand (**✊ Rock / 🖐️ Paper / ✌️ Scissors**) in front of the camera.
6. **MediaPipe Hand Landmarker** processes the live camera feed to detect hand landmarks in real time.
7. A **gesture classifier** interprets the landmarks into a Rock / Paper / Scissors move.
8. The **AI opponent** generates its own move.
9. The result is displayed with animations and the session score is updated.
10. The player can see a **Statistics** history of all past games.

---

## Architecture

The project follows **Feature-First MVVM** with **Riverpod** for state management.

### Pattern Summary

```
UI (View) ← ViewModel (Riverpod StateNotifier) ← Repository ← Service
```

- **View** — pure Flutter widgets, no business logic
- **ViewModel** — Riverpod `StateNotifier` / `AsyncNotifier`, owns UI state
- **Repository** — abstracts data sources, testable
- **Service** — camera, MediaPipe, storage, external APIs

### State Management: Riverpod

- All application state is managed via `flutter_riverpod`
- Providers are scoped to features
- Global `ProviderScope` wraps the entire app in `main.dart`
- **No `Provider` package, no `InheritedWidget`, no `setState` for shared state**

### Navigation: go_router

- All navigation is centralized in `lib/core/routes/`
- Route strings are constants in `AppRoutes` — never use raw strings
- Custom page transitions are defined in `transitions.dart`
- A `RouteObserver` is wired in for future analytics

---

## Project Structure

```
StonePaper/
├── lib/
│   ├── main.dart                    # Entry point — ProviderScope → MyApp
│   ├── app.dart                     # MaterialApp.router wired to appRouterProvider
│   │
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart      # AppColors, AppGlassTokens — all color constants
│   │   │   ├── app_gradients.dart   # AppGradients — brand/secondary/glow gradients
│   │   │   ├── app_shadows.dart     # AppShadows — glow effects
│   │   │   ├── app_sizes.dart       # AppSpacing, AppRadii — spacing + border radius tokens
│   │   │   ├── app_typography.dart  # AppTypography — Orbitron (display) + Exo2 (body)
│   │   │   ├── app_animations.dart  # AppAnimations — shared duration constants
│   │   │   └── app_strings.dart     # Centralized string constants
│   │   │
│   │   ├── theme/
│   │   │   ├── app_theme.dart       # AppTheme — single access point for ALL design tokens
│   │   │   ├── dark_theme.dart      # ThemeData for dark mode
│   │   │   └── light_theme.dart     # ThemeData for light mode
│   │   │
│   │   ├── routes/
│   │   │   ├── app_routes.dart      # AppRoutes — static route string constants
│   │   │   ├── app_router.dart      # appRouterProvider — GoRouter instance (Riverpod)
│   │   │   ├── transitions.dart     # Custom page transitions (slideFade, scale, etc.)
│   │   │   ├── route_observer.dart  # RouteObserver for analytics
│   │   │   └── navigation_helpers.dart  # Extension methods on BuildContext
│   │   │
│   │   ├── widgets/
│   │   │   ├── background/
│   │   │   │   └── animated_background.dart  # Shared AnimatedBackground widget (Phase 5)
│   │   │   ├── branding/
│   │   │   │   └── logo_widget.dart          # LogoWidget — zap icon in gradient container
│   │   │   ├── buttons/
│   │   │   │   ├── primary_button.dart       # PrimaryButton — gradient CTA
│   │   │   │   └── secondary_button.dart     # SecondaryButton — glass border style
│   │   │   ├── cards/
│   │   │   │   ├── glass_card.dart           # GlassCard — frosted glass surface
│   │   │   │   ├── move_card.dart            # MoveCard — game move display
│   │   │   │   └── stat_card.dart            # StatCard — statistics display
│   │   │   ├── dialogs/
│   │   │   │   └── app_dialog.dart           # AppDialog — themed modal dialogs
│   │   │   ├── indicators/
│   │   │   │   ├── app_loading_indicator.dart # Loading spinner
│   │   │   │   └── status_badge.dart          # StatusBadge — pill/tag indicators
│   │   │   ├── navigation/
│   │   │   │   └── (nav bar components)
│   │   │   └── responsive/
│   │   │       └── responsive_helpers.dart    # LayoutBuilder breakpoint helpers
│   │   │
│   │   └── utils/
│   │       └── (utility functions)
│   │
│   ├── features/
│   │   ├── splash/
│   │   │   └── view/
│   │   │       └── splash_screen.dart    # ✅ DONE — animated brand intro, auto-nav
│   │   │
│   │   ├── onboarding/
│   │   │   └── view/
│   │   │       └── onboarding_screen.dart  # ✅ DONE — hero, feature pills, Get Started
│   │   │
│   │   ├── home/
│   │   │   └── view/
│   │   │       └── home_screen.dart      # ✅ DONE — dashboard, stats, Play Game button
│   │   │
│   │   ├── game/
│   │   │   └── view/
│   │   │       └── game_screen.dart      # 🔲 PLACEHOLDER — Phase 10 target
│   │   │
│   │   └── statistics/
│   │       └── (Phase 18/19 target)
│   │
│   ├── services/
│   │   ├── camera/                  # Phase 14 — CameraController integration
│   │   ├── mediapipe/               # Phase 14/15 — Hand Landmarker + gesture classifier
│   │   └── storage/                 # Phase 19 — SharedPreferences persistence
│   │
│   └── shared/
│       └── (shared models, extensions)
│
├── test/
│   ├── widget_test.dart             # App smoke test
│   ├── core/
│   │   ├── navigation_test.dart     # go_router navigation flow tests
│   │   └── widgets_test.dart        # Core widget tests
│   └── features/
│       ├── splash/splash_screen_test.dart
│       ├── onboarding/onboarding_screen_test.dart
│       └── home/home_screen_test.dart
│
└── assets/
    └── models/
        └── hand_landmarker.task     # MediaPipe hand landmark model (bundled)
```

---

## Design System — AppTheme

All design tokens are accessed through a single static class: **`AppTheme`**

```dart
import 'package:stone_paper/core/theme/app_theme.dart';

// Usage pattern:
AppTheme.colors.textPrimary
AppTheme.text.displayMedium
AppTheme.spacing.xl
AppTheme.gradients.primary
AppTheme.radii.buttonRadius
AppTheme.shadows.primaryGlow
AppTheme.glass.white10
AppTheme.animations.fast
```

### Typography

| Style | Font | Size | Weight | Use |
|---|---|---|---|---|
| `displayLarge` | Orbitron | 36 | 900 | Splash logo |
| `displayMedium` | Orbitron | 28 | 900 | Screen titles |
| `displaySmall` | Orbitron | 22 | 900 | Section titles |
| `headingMedium` | Orbitron | 18 | 700 | App bar title |
| `headingSmall` | Orbitron | 14 | 700 | Labels |
| `bodyLarge` | Exo 2 | 14 | 400 | Body text |
| `bodyMedium` | Exo 2 | 13 | 400 | Secondary text |
| `caption` | Exo 2 | 11 | 400 | Small labels |
| `buttonText` | Exo 2 | 16 | 700 | Button labels |

### Brand Colors

```
Purple:  #7C3AED   (primary brand)
Blue:    #2563EB
Cyan:    #06B6D4   (accent)
Success: #22C55E
Error:   #F87171
Gold:    #FBBF24
White:   #E2E8F0
Muted:   #64748B / #475569
```

### Brand Gradient (primary)
```
#7C3AED → #06B6D4   (purple → cyan)
```

---

## Navigation Flow

```
App Launch
    ↓
/ (SplashScreen)          — 3s animated intro → auto-navigate
    ↓
/onboarding               — feature intro → "Get Started" button
    ↓
/home                     — main dashboard
    ↓ (Play Game button)
/game                     — game screen (Phase 10+)
```

### Route Constants (`AppRoutes`)
```dart
AppRoutes.splash      // '/'
AppRoutes.onboarding  // '/onboarding'
AppRoutes.home        // '/home'
AppRoutes.game        // '/game'
```

### Navigation Rule
Always use `context.go(AppRoutes.xxx)` or `context.push(AppRoutes.xxx)`.  
**Never use raw strings. Never use `Navigator.push`.**

### Page Transitions (Phase 6)
- `Splash → Onboarding`: scale + fade (500ms, easeOutBack)
- `Onboarding → Home`: slide from right + fade (380ms, easeOut)
- `Home → Game`: slide from bottom + fade (380ms, easeOut)

---

## Key Dependencies

| Package | Version | Purpose |
|---|---|---|
| `flutter_riverpod` | ^3.3.2 | State management |
| `go_router` | ^17.2.3 | Declarative routing |
| `google_fonts` | ^8.1.0 | Orbitron + Exo 2 fonts |
| `camera` | ^0.12.0+1 | Camera feed (Phase 14+) |
| `permission_handler` | ^12.0.3 | Camera permissions (Phase 14+) |
| `shared_preferences` | ^2.5.5 | Stats persistence (Phase 19+) |
| `flutter_animate` | ^4.5.2 | Animation utilities |
| `lottie` | ^3.3.3 | Lottie animation support |

---

## AnimatedBackground Widget

The shared animated background used across **all screens**:

```dart
import 'package:stone_paper/core/widgets/background/animated_background.dart';

// Always used like this in every screen:
Scaffold(
  body: Stack(
    children: [
      const Positioned.fill(child: AnimatedBackground()),
      // screen content here
    ],
  ),
)
```

**Rules:**
- Never create a screen-specific background
- Never copy `AnimatedBackground` code into a screen
- Never add particles on top of `AnimatedBackground` — it is the single source of truth

---

## Reusable Components (Phase 4)

### PrimaryButton
```dart
PrimaryButton(
  label: 'Play Game',
  icon: Icons.play_arrow_rounded,       // optional leading icon
  trailingIcon: Icons.arrow_forward,    // optional trailing icon
  onPressed: () { ... },
  isDisabled: false,
  isLoading: false,
)
```
Style: full-width gradient button (purple→cyan), 58px height, Exo 2 bold.

### SecondaryButton
```dart
SecondaryButton(
  label: 'How to Play',
  icon: Icons.info_outline_rounded,
  onPressed: () { ... },
  height: 58.0,
)
```
Style: glass background, white 10% border, press/hover scale animation.

### GlassCard
```dart
GlassCard(
  padding: EdgeInsets.all(AppTheme.spacing.xl),
  borderRadius: AppTheme.radii.cardRadius,
  child: ...,
)
```
Style: white 4–8% opacity background, white 10% border, subtle blur.

### StatCard
```dart
StatCard(
  label: 'Wins',
  value: '8',
  valueColor: Color(0xFF22C55E),   // optional
)
```

### StatusBadge
```dart
StatusBadge(
  label: 'AI Powered',
  icon: Icons.psychology,
  showDot: false,
  statusType: BadgeStatusType.detecting,
)
```

### LogoWidget
```dart
LogoWidget(
  size: 40,
  iconSize: 18,
  borderRadius: 12,
)
```
Contains a zap icon in a purple→cyan gradient container.

---

## Screen Implementation Status

| Phase | Feature | Status | Notes |
|---|---|---|---|
| 1 | Project Foundation | ✅ Done | Architecture, folder structure, Riverpod, go_router |
| 2 | Assets & Dependencies | ✅ Done | pubspec, hand_landmarker.task, fonts |
| 3 | Global Design System | ✅ Done | AppTheme, all tokens, AppTypography |
| 4 | Reusable Components | ✅ Done | PrimaryButton, SecondaryButton, GlassCard, StatCard, StatusBadge, LogoWidget, AppDialog, MoveCard |
| 5 | AnimatedBackground | ✅ Done | Shared animated background with particles/grid |
| 6 | Navigation & Routing | ✅ Done | go_router, AppRoutes, transitions, RouteObserver |
| 7 | Splash Screen | ✅ Done | Animated logo, brand text, auto-navigation after 3s |
| 8 | Onboarding Screen | ✅ Done | Hero, feature pills, staggered entrance, Get Started nav |
| 9 | Home Screen | ✅ Done | Dashboard, mock stats, animated gestures, Play/HowToPlay |
| 10 | Game Screen UI | 🔲 Next | Camera placeholder, score display, move UI, countdown |
| 11 | Game ViewModel | 🔲 Pending | Riverpod game state, session score |
| 12 | How To Play Sheet | 🔲 Pending | Bottom sheet, phase explanations |
| 13 | Result Overlay | 🔲 Pending | Win/lose/draw animations |
| 14 | Camera Integration | 🔲 Pending | CameraController, permission handling |
| 15 | MediaPipe Integration | 🔲 Pending | hand_landmarker.task, landmark detection |
| 16 | Gesture Classifier | 🔲 Pending | Landmark → Rock/Paper/Scissors logic |
| 17 | AI Opponent | 🔲 Pending | AI move generation strategy |
| 18 | Real Riverpod State | 🔲 Pending | Replace mock data with real providers |
| 19 | Persistence | 🔲 Pending | SharedPreferences, statistics repository |
| 20 | Polish & Testing | 🔲 Pending | Full regression, accessibility, performance |

---

## What Phase 9 (Home Screen) Currently Contains

The Home Screen (`lib/features/home/view/home_screen.dart`) is fully implemented with:

- **App bar**: "Ready to play?" caption + "AI Battle" Orbitron title + animated `LogoWidget` with pulsing glow
- **Hero section**: floating ✊ 🖐️ ✌️ gesture icons (staggered float animation), "ROCK PAPER" white title, "SCISSORS AI" gradient ShaderMask, tagline
- **Stats section**: "YOUR STATS" header with rotating trophy icon + 4 `StatCard`s (Played/Wins/Losses/Win%) with count-up animation — **all MOCK data** (`Played: 12, Wins: 8, Losses: 4, Win%: 67%`)
- **Action area**: `PrimaryButton` "Play Game" → `context.go(AppRoutes.game)` and `SecondaryButton` "How to Play" → temporary SnackBar placeholder (Phase 12 will replace)
- **Animations**: 1000ms coordinated entrance controller (app bar, hero, actions), ambient looping controller (gestures, glow, trophy), hero glow pulse controller
- **Responsive**: `SingleChildScrollView` + `ConstrainedBox(minHeight)` + `Column(mainAxisSize.min)` — scrollable on short screens, no Spacer/IntrinsicHeight inside ScrollView

---

## Critical Rules — Do NOT Break These

1. **Never use `Spacer` or `IntrinsicHeight` inside `SingleChildScrollView`** — causes rendering assertion loops every animation frame.
2. **Never use `pumpAndSettle` in tests** — `AnimatedBackground` has looping animations that never settle. Use `pump(Duration(milliseconds: N))` instead.
3. **Never add raw route strings** — always use `AppRoutes.xxx` constants.
4. **Never use `Navigator.push`** — all navigation goes through go_router.
5. **Never create a second `AnimatedBackground`** — it is the single shared background.
6. **Never create duplicate component versions** (`HomePrimaryButton`, `HomeStatCard`, etc.) — always reuse Phase 4 components.
7. **Never introduce Riverpod providers for mock/static data** — static local constants only until Phase 18.
8. **Never access camera/MediaPipe before Phase 14** — the `services/camera/` and `services/mediapipe/` directories are scaffolded but intentionally empty.

---

## Running the Project

```bash
# Install dependencies
flutter pub get

# Run on Chrome (current dev target)
flutter run -d chrome

# Run on Android
flutter run -d android

# Run tests
flutter test

# Analyze
flutter analyze
```

---

## Test Status

All 29 tests currently pass:

```
flutter analyze  → No issues found
flutter test     → 29/29 passed
```

Test files:
- `test/widget_test.dart` — App smoke test
- `test/core/navigation_test.dart` — Route navigation flow
- `test/core/widgets_test.dart` — Core widget tests
- `test/features/splash/splash_screen_test.dart` — Splash screen
- `test/features/onboarding/onboarding_screen_test.dart` — Onboarding screen
- `test/features/home/home_screen_test.dart` — Home screen

---

## What Comes Next (Phase 10)

**Phase 10 — Game Screen UI** — build the complete game interface:
- Camera viewfinder placeholder area
- Score display (Player vs AI)
- Move display cards (`MoveCard` — already exists in Phase 4)
- Countdown timer
- Play/Stop controls
- Phase-based game state UI (waiting → countdown → detecting → result)

The `GameScreen` at `lib/features/game/view/game_screen.dart` is currently a plain placeholder.  
**Camera and MediaPipe are NOT implemented yet** — those come in Phase 14+.

---

## MediaPipe Asset

The file `assets/models/hand_landmarker.task` is already bundled in the app. It is the MediaPipe Hand Landmarker model that will be loaded by the MediaPipe service in Phase 14/15. It is declared in `pubspec.yaml` under `flutter: assets:`.

---

*This README was written to provide complete project context for continued AI-assisted development. The codebase is actively being built phase by phase. Do not skip phases or implement features ahead of their designated phase.*

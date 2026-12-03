# Flutter Chess

A cross-platform chess mobile application built with Flutter for the Mobile Applications Development course at **Instituto Tecnológico de Mérida**. The app supports single-player matches against the Stockfish chess engine as well as real-time online multiplayer powered by Firebase and Supabase.

## Features

- **Play vs. Computer (Stockfish):** Challenge an integrated Stockfish UCI chess engine with selectable **Easy**, **Medium**, and **Hard** difficulty levels.
- **Real-Time Online Multiplayer:** Create or join live matches against other players with automatic matchmaking and real-time board state synchronization via Cloud Firestore.
- **Time Controls & Increments:** Choose from **Bullet** (`1+0`, `2+1`, `3+0`), **Blitz** (`3+2`, `5+0`, `5+3`), **Rapid** (`10+0`, `10+5`, `15+10`), **Classical** (`30+0`, `30+20`), or **Custom** per-player timers with increment support.
- **Chess Engine & Interactive Board:** Full legal move validation, FEN position tracking, checkmate/stalemate/timeout detection, board flipping, and Merida piece styling.
- **Authentication & User Profiles:** Email and password sign-up/sign-in with duplicate-account checks, persistent sessions via `shared_preferences`, and custom profile avatar uploads from camera or gallery hosted on Supabase Storage.

## Tech Stack

- **Framework:** Flutter & Dart
- **State Management:** `provider`
- **Chess Logic & UI:** `bishop`, `squares`, `square_bishop`
- **AI Engine:** `stockfish` (UCI protocol)
- **Backend & Storage:** Firebase Authentication, Cloud Firestore, Supabase Storage
- **Utilities:** `shared_preferences`, `image_picker`, `uuid`

## Project Structure

```text
lib/
├── authentication/    # Login and sign-up screens
├── helper/            # Time formatters, form decorations, and Stockfish UCI commands
├── main_screens/      # Landing, main menu, time selection, game setup, game board, settings, and about screens
├── models/            # UserModel and GameModel Firestore data models
├── providers/         # AuthenticationProvider and GameProvider state controllers
├── service/           # AssetsManager for centralized asset paths
├── widgets/           # Reusable buttons, radio tiles, custom time pickers, and snackbars
├── constants.dart     # App routes, Firestore keys, and game enums
└── main.dart          # Application entry point and MultiProvider setup

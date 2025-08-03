# Snake Game in Flutter

A classic Snake game built with Flutter, demonstrating clean state management using the Riverpod package.

## Features

-   Classic grid-based snake movement.
-   Food consumption that increases the snake's length and the player's score.
-   Collision detection with walls and the snake's own body.
-   Game over screen with the final score.
-   "Start" and "Restart" functionality.
-   Intuitive swipe controls for directing the snake.

## Getting Started

Follow these instructions to get a copy of the project up and running on your local machine for development and testing.

### Prerequisites

Make sure you have the Flutter SDK installed on your machine. For more information, see the [official Flutter documentation](https://flutter.dev/docs/get-started/install).

### Installation & Running

1.  **Clone the repository:**
    ```sh
    git clone <repository-url>
    cd flutter_application_snake
    ```

2.  **Install dependencies:**
    Run the following command in the project's root directory:
    ```sh
    flutter pub get
    ```

3.  **Run the application:**
    Connect a device or start an emulator, then run:
    ```sh
    flutter run
    ```

## Project Architecture

This project follows a clean architecture pattern, separating the UI from the business logic. We use the **Riverpod** package for state management, which helps maintain this separation effectively.

### Core Components

1.  **`GameState` (`lib/game_logic.dart`)**
    -   An **immutable** class that holds all the data required to represent a single frame of the game (snake's position, food's position, score, etc.).
    -   Using an immutable state with a `copyWith` method ensures that the state is predictable and prevents accidental mutations. Each change creates a new state object, which is ideal for reactive frameworks.

2.  **`GameNotifier` (`lib/game_logic.dart`)**
    -   A `StateNotifier` that owns the `GameState`.
    -   It contains all the game's business logic: starting the game, moving the snake, handling food consumption, checking for collisions, and changing direction.
    -   It's the single source of truth for the game's state. The UI only *observes* this notifier and reacts to its changes.

3.  **`gameProvider` (`lib/game_logic.dart`)**
    -   A global `StateNotifierProvider` that creates and provides the `GameNotifier` instance to the rest of the application.
    -   This allows any widget in the tree to access the game's state and logic without needing to pass it down manually.

4.  **UI Widgets (`lib/main.dart`)**
    -   The UI is built with `ConsumerWidget`s, which can "listen" to providers.
    -   `ref.watch(gameProvider)` is used to get the current `GameState` and automatically rebuild the widget whenever the state changes.
    -   `ref.read(gameProvider.notifier)` is used to call methods on the `GameNotifier` (like `startGame()` or `setDirection()`) to trigger state updates.

### Why Riverpod?

-   **Decoupling**: Riverpod decouples the business logic from the UI. The `GameNotifier` has no knowledge of Flutter or the widgets that are using it.
-   **Simplicity**: It provides a simple and consistent way to access and modify state from anywhere in the widget tree.
-   **Performance**: Riverpod ensures that only the widgets that depend on a specific piece of state are rebuilt when that state changes, preventing unnecessary UI updates.
-   **Testability**: Since the logic is isolated in `GameNotifier`, it can be easily unit-tested without needing to build a widget tree. 



<img width="472" height="1029" alt="image" src="https://github.com/user-attachments/assets/4edc3dab-f4b8-4b35-aa2f-143810c84cd1" /> 


<img width="453" height="1044" alt="image" src="https://github.com/user-attachments/assets/c7f05606-a191-4624-abf3-29670c36d30f" /> 


<img width="482" height="978" alt="image" src="https://github.com/user-attachments/assets/c64ac1bb-c277-47f5-a4aa-06b089430f2f" />






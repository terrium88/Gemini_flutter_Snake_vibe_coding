import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int gridSize = 20;

/// Типи їжі, які можуть з'являтися у грі.
enum FoodType { red, yellow, blue }

/// Імутабельний клас для представлення їжі на ігровому полі.
@immutable
class Food {
  final Offset position;
  final FoodType type;

  const Food({required this.position, required this.type});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Food &&
          runtimeType == other.runtimeType &&
          position == other.position &&
          type == other.type;

  @override
  int get hashCode => position.hashCode ^ type.hashCode;
}

/// Імутабельний клас, що зберігає повний стан гри.
@immutable
class GameState {
  final List<Offset> snakeBody;
  final List<Food> foods;
  final String direction;
  final int score;
  final bool isGameOver;
  final bool isPaused;

  const GameState({
    required this.snakeBody,
    required this.foods,
    required this.direction,
    required this.score,
    required this.isGameOver,
    required this.isPaused,
  });

  GameState copyWith({
    List<Offset>? snakeBody,
    List<Food>? foods,
    String? direction,
    int? score,
    bool? isGameOver,
    bool? isPaused,
  }) {
    return GameState(
      snakeBody: snakeBody ?? this.snakeBody,
      foods: foods ?? this.foods,
      direction: direction ?? this.direction,
      score: score ?? this.score,
      isGameOver: isGameOver ?? this.isGameOver,
      isPaused: isPaused ?? this.isPaused,
    );
  }
}

/// Керує станом гри та містить всю ігрову логіку.
class GameNotifier extends StateNotifier<GameState> {
  final Random _random = Random();
  Timer? _timer;

  GameNotifier() : super(_initialState());

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static GameState _initialState() => const GameState(
      // Початковий стан - гра закінчена, щоб показати кнопку "Start"
      snakeBody: [],
      foods: [],
      direction: 'right',
      score: 0,
      isGameOver: true,
      isPaused: false);

  /// Ініціалізує або скидає гру до початкових значень.
  void initializeGame() {
    final snakeHead = Offset((gridSize / 2).floorToDouble(), (gridSize / 2).floorToDouble());
    final initialSnakeBody = [snakeHead, Offset(snakeHead.dx - 1, snakeHead.dy)];

    List<Food> initialFoods = [];
    List<Offset> occupiedSpots = List.from(initialSnakeBody);

    // Створюємо 3 початкові одиниці їжі
    for (int i = 0; i < 3; i++) {
      final newFood = _generateRandomFood(occupiedSpots);
      initialFoods.add(newFood);
      occupiedSpots.add(newFood.position);
    }

    state = GameState(
      snakeBody: initialSnakeBody,
      foods: initialFoods,
      direction: 'right',
      score: 0,
      isGameOver: false,
      isPaused: false,
    );
  }

  /// Запускає ігровий цикл.
  void startGame() {
    _timer?.cancel(); // Скасовуємо попередній таймер, якщо він існує
    initializeGame(); // Скидаємо гру до початкового стану

    // Запускаємо таймер, який викликає `moveSnake` кожні 200 мс
    _timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      moveSnake();
    });
  }

  /// Обробляє один крок руху змійки.
  void moveSnake() {
    if (state.isGameOver) {
      _timer?.cancel();
      return;
    }

    List<Offset> newBody = List.from(state.snakeBody);

    // Визначаємо поточну позицію голови
    Offset head = newBody.first;
    Offset newHead;

    // Обчислюємо нову позицію голови на основі напрямку руху
    switch (state.direction) {
      case 'up':
        newHead = Offset(head.dx, head.dy - 1);
        break;
      case 'down':
        newHead = Offset(head.dx, head.dy + 1);
        break;
      case 'left':
        newHead = Offset(head.dx - 1, head.dy);
        break;
      case 'right':
        newHead = Offset(head.dx + 1, head.dy);
        break;
      default:
        return;
    }

    // Перевірка на зіткнення перед оновленням стану.
    if (_checkCollisions(newHead)) {
      // Якщо є зіткнення, завершуємо гру.
      _timer?.cancel();
      state = state.copyWith(isGameOver: true);
      return;
    }

    // 4. Оновлення логіки: обробка взаємодії з новими видами їжі.
    int foodIndex = state.foods.indexWhere((food) => food.position == newHead);

    if (foodIndex != -1) {
      // Змійка з'їла їжу
      final eatenFood = state.foods[foodIndex];
      final newScore = state.score + 1;
      newBody.insert(0, newHead); // Додаємо нову голову

      // Застосовуємо ефект від їжі
      switch (eatenFood.type) {
        case FoodType.red:
          // Зростання на 1 (хвіст не видаляється)
          break;
        case FoodType.yellow:
          // 1. Жовта їжа: збільшення на два сегменти
          newBody.add(newBody.last);
          break;
        case FoodType.blue:
          // 2. Синя їжа: зменшення на один сегмент
          if (newBody.length > 3) {
            newBody.removeLast();
            newBody.removeLast();
          } else {
            newBody.removeLast();
          }
          break;
      }

      // Видаляємо з'їдену їжу та генеруємо нову
      List<Food> newFoods = List.from(state.foods);
      newFoods.removeAt(foodIndex);
      final occupiedSpots = [...newBody, ...newFoods.map((f) => f.position)];
      newFoods.add(_generateRandomFood(occupiedSpots));

      state = state.copyWith(
        snakeBody: newBody,
        foods: newFoods,
        score: newScore,
      );
    } else {
      newBody.insert(0, newHead); // Додаємо нову голову
      newBody.removeLast(); // Видаляємо хвіст
      state = state.copyWith(snakeBody: newBody);
    }
  }

  /// Встановлює новий напрямок руху змійки.
  void setDirection(String newDirection) {
    // Не дозволяємо змінювати напрямок, якщо гра закінчена
    if (state.isGameOver || state.isPaused) return;

    // Переконуємося, що змійка не може рухатися у протилежному напрямку
    final currentDirection = state.direction;
    if (currentDirection == 'up' && newDirection == 'down') return;
    if (currentDirection == 'down' && newDirection == 'up') return;
    if (currentDirection == 'left' && newDirection == 'right') return;
    if (currentDirection == 'right' && newDirection == 'left') return;

    // Оновлюємо напрямок
    state = state.copyWith(direction: newDirection);
  }

  /// Перемикає стан паузи гри.
  void togglePause() {
    if (state.isGameOver) return;

    if (state.isPaused) {
      // Відновлення гри
      _timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
        moveSnake();
      });
    } else {
      // Пауза гри
      _timer?.cancel();
    }
    state = state.copyWith(isPaused: !state.isPaused);
  }

  /// Перевіряє зіткнення голови зі стінами або власним тілом.
  bool _checkCollisions(Offset newHead) {
    // 2. Цей метод має перевіряти зіткнення зі стінами...
    if (newHead.dx < 0 ||
        newHead.dx >= gridSize ||
        newHead.dy < 0 ||
        newHead.dy >= gridSize) {
      return true;
    }

    // ...та з власним тілом.
    // Перевіряємо, чи не збігається нова позиція голови з будь-якою частиною тіла.
    for (final part in state.snakeBody) {
      if (part == newHead) {
        return true;
      }
    }

    return false;
  }

  /// Генерує нову одиницю їжі з випадковим типом та позицією.
  Food _generateRandomFood(List<Offset> occupiedSpots) {
    // 3. Логіка появи: визначення типу їжі за ймовірністю
    final double randomValue = _random.nextDouble();
    FoodType type;
    if (randomValue < 0.60) {
      // 60%
      type = FoodType.red;
    } else if (randomValue < 0.85) {
      // 25%
      type = FoodType.yellow;
    } else {
      // 15%
      type = FoodType.blue;
    }

    Offset foodPosition;
    do {
      foodPosition = Offset(
        _random.nextInt(gridSize).toDouble(),
        _random.nextInt(gridSize).toDouble(),
      );
    } while (occupiedSpots.contains(foodPosition));
    return Food(position: foodPosition, type: type);
  }
}

/// Глобальний провайдер для доступу до `GameNotifier` та його стану з UI.
final gameProvider = StateNotifierProvider<GameNotifier, GameState>((ref) {
  return GameNotifier();
});
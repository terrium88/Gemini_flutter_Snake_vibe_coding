import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'game_logic.dart';

void main() async {
  // Гарантує, що всі необхідні "зв'язки" з нативною платформою ініціалізовані.
  WidgetsFlutterBinding.ensureInitialized();
  // `ProviderScope` робить провайдери доступними для всього дерева віджетів.
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snake Game',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          brightness: Brightness.dark, textTheme: GoogleFonts.orbitronTextTheme(Theme.of(context).textTheme)),
      home: const SnakeGameScreen(),
    );
  }
}

/// Головний екран гри, що успадковується від `ConsumerStatefulWidget` для доступу до Riverpod та керування станом UI.
class SnakeGameScreen extends ConsumerStatefulWidget {
  const SnakeGameScreen({super.key});

  @override
  ConsumerState<SnakeGameScreen> createState() => _SnakeGameScreenState();
}

class _SnakeGameScreenState extends ConsumerState<SnakeGameScreen> {
  // Зберігаємо розрахований розмір клітинки для позиціонування елементів.
  double _cellSize = 0;

  @override
  Widget build(BuildContext context) {
    // `ref.watch` слухає зміни стану гри та перебудовує UI.
    final gameState = ref.watch(gameProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.0,
            colors: [Color(0xFF161B22), Color(0xFF0D1117)],
          ),
        ),
        child: SafeArea(
          child: Column(
            // Розподіляємо простір рівномірно між елементами.
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Віджет для відображення поточного рахунку.
                  Text(
                    'SCORE: ${gameState.score}',
                    style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, shadows: [
                      const Shadow(blurRadius: 10, color: Colors.cyan),
                      const Shadow(blurRadius: 20, color: Colors.cyan),
                    ]),
                  ),
                  const SizedBox(width: 20),
                  // Кнопка паузи
                  if (!gameState.isGameOver)
                    NeonButton(
                      onPressed: () => ref.read(gameProvider.notifier).togglePause(),
                      child: Icon(gameState.isPaused ? Icons.play_arrow : Icons.pause, color: Colors.white, size: 32),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                // GestureDetector тепер обгортає всю ігрову зону.
                child: GestureDetector(
                onVerticalDragEnd: (details) {
                  if (details.primaryVelocity != null) {
                    if (details.primaryVelocity! < 0) {
                      ref.read(gameProvider.notifier).setDirection('up');
                    } else if (details.primaryVelocity! > 0) {
                      ref.read(gameProvider.notifier).setDirection('down');
                    }
                  }
                },
                onHorizontalDragEnd: (details) {
                  if (details.primaryVelocity != null) {
                    if (details.primaryVelocity! < 0) {
                      ref.read(gameProvider.notifier).setDirection('left');
                    } else if (details.primaryVelocity! > 0) {
                      ref.read(gameProvider.notifier).setDirection('right');
                    }
                  }
                },
                  // LayoutBuilder дозволяє отримати розміри ігрового поля та розрахувати розмір клітинки.
                  child: LayoutBuilder(builder: (context, constraints) {
                    _cellSize = constraints.maxWidth / gridSize;
                    return AspectRatio(
                      aspectRatio: 1.0,
                      // Stack дозволяє накладати анімовані віджети поверх сітки.
                      child: Stack(
                        children: [
                          const GameGrid(),
                          // Анімований рух змійки.
                          ...gameState.snakeBody.asMap().entries.map((entry) {
                            final index = entry.key;
                            final pos = entry.value;
                            final isHead = index == 0;
                            return AnimatedPositioned(
                              key: ValueKey(index),
                              duration: const Duration(milliseconds: 190),
                              curve: Curves.easeOut,
                              left: pos.dx * _cellSize,
                              top: pos.dy * _cellSize,
                              child: Container(
                                width: _cellSize,
                                height: _cellSize,
                                padding: const EdgeInsets.all(1.5),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF00F260), Color(0xFF0575E6)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(4.0),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.green.withAlpha(128),
                                        blurRadius: 5,
                                        spreadRadius: 1,
                                      )
                                    ],
                                  ),
                                  // Виділяємо голову змійки
                                  child: isHead
                                      ? Center(child: _buildSnakeHead(gameState.direction))
                                      : null,
                                ),
                              ),
                            );
                          }),
                          // Пульсуюча їжа.
                          ...gameState.foods.map((food) {
                            return Positioned(
                              key: ValueKey(food),
                              left: food.position.dx * _cellSize,
                              top: food.position.dy * _cellSize,
                              child: PulsatingFoodWidget(food: food, size: _cellSize),
                            );
                          }),
                          // Оверлей "Paused".
                          if (gameState.isPaused && !gameState.isGameOver)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(204),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.yellow.withAlpha(128)),
                                  boxShadow: [BoxShadow(color: Colors.yellow.withAlpha(128), blurRadius: 15)],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'PAUSED',
                                      style: TextStyle(color: Colors.yellow, fontSize: 48, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 10),
                                    NeonButton(
                                      onPressed: () => ref.read(gameProvider.notifier).togglePause(),
                                      text: 'RESUME',
                                    ),
                                  ],
                              ),
                            )),
                          // Оверлей "Game Over".
                          if (gameState.isGameOver)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(204),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.red.withAlpha(128)),
                                  boxShadow: [BoxShadow(color: Colors.red.withAlpha(128), blurRadius: 15)],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (gameState.snakeBody.isNotEmpty)
                                      const Text(
                                        'GAME OVER',
                                        style: TextStyle(color: Colors.red, fontSize: 48, fontWeight: FontWeight.bold),
                                      ),
                                    const SizedBox(height: 10),
                                    NeonButton(
                                      onPressed: () => ref.read(gameProvider.notifier).startGame(),
                                      text: gameState.snakeBody.isEmpty ? 'START' : 'RESTART',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const ControlButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSnakeHead(String direction) {
    switch (direction) {
      case 'up':
        return const RotatedBox(
            quarterTurns: -1, child: Icon(Icons.chevron_right, color: Colors.black54, size: 12));
      case 'down':
        return const RotatedBox(
            quarterTurns: 1, child: Icon(Icons.chevron_right, color: Colors.black54, size: 12));
      case 'left':
        return const RotatedBox(
            quarterTurns: 2, child: Icon(Icons.chevron_right, color: Colors.black54, size: 12));
      case 'right':
      default:
        return const Icon(Icons.chevron_right, color: Colors.black54, size: 12);
    }
  }
}

/// Віджет, що візуалізує фонову ігрову сітку.
class GameGrid extends StatelessWidget {
  const GameGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF010409).withAlpha(204),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.cyan.withAlpha(51)),
          boxShadow: [
            BoxShadow(color: Colors.cyan.withAlpha(51), blurRadius: 10, spreadRadius: 2),
          ]),
      child: GridView.builder(
        itemCount: gridSize * gridSize,
        physics: const NeverScrollableScrollPhysics(), // Забороняємо скрол
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: gridSize),
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.all(1.0),
            child: Container(color: Colors.transparent),
          );
        },
      ),
    );
  }
}

/// Віджет для їжі, що створює ефект пульсації.
class PulsatingFoodWidget extends StatefulWidget {
  final Food food;
  final double size;

  const PulsatingFoodWidget({
    super.key,
    required this.food,
    required this.size,
  });

  @override
  State<PulsatingFoodWidget> createState() => _PulsatingFoodWidgetState();
}

class _PulsatingFoodWidgetState extends State<PulsatingFoodWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color foodColor;
    switch (widget.food.type) {
      case FoodType.red:
        foodColor = const Color(0xFFFF006E);
        break;
      case FoodType.yellow:
        foodColor = const Color(0xFFF8FF00);
        break;
      case FoodType.blue:
        foodColor = const Color(0xFF00BFFF);
        break;
    }

    return ScaleTransition(
      scale: _animation,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Container(
            decoration: BoxDecoration(
              color: foodColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: foodColor.withAlpha(204), blurRadius: 12, spreadRadius: 2),
                BoxShadow(color: foodColor.withAlpha(128), blurRadius: 20, spreadRadius: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Віджет з кнопками для керування рухом змійки.
class ControlButtons extends ConsumerWidget {
  const ControlButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const buttonColor = Color(0xFF21262D);
    const iconColor = Color(0xFFC9D1D9);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ControlButton(
          icon: Icons.arrow_upward,
          onPressed: () => ref.read(gameProvider.notifier).setDirection('up'),
          color: buttonColor,
          iconColor: iconColor,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ControlButton(
              icon: Icons.arrow_back,
              onPressed: () => ref.read(gameProvider.notifier).setDirection('left'),
              color: buttonColor,
              iconColor: iconColor,
            ),
            const SizedBox(width: 60),
            ControlButton(
              icon: Icons.arrow_forward,
              onPressed: () => ref.read(gameProvider.notifier).setDirection('right'),
              color: buttonColor,
              iconColor: iconColor,
            ),
          ],
        ),
        ControlButton(
          icon: Icons.arrow_downward,
          onPressed: () => ref.read(gameProvider.notifier).setDirection('down'),
          color: buttonColor,
          iconColor: iconColor,
        ),
      ],
    );
  }
}

class ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final Color iconColor;

  const ControlButton(
      {super.key, required this.icon, required this.onPressed, required this.color, required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        margin: const EdgeInsets.all(4),
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withAlpha(26)),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(77), blurRadius: 5, offset: const Offset(2, 2))],
        ),
        child: Icon(icon, color: iconColor, size: 32),
      ),
    );
  }
}

class NeonButton extends StatelessWidget {
  final String text;
  final Widget? child;
  final VoidCallback onPressed;

  const NeonButton({super.key, this.text = '', this.child, required this.onPressed})
      : assert(text != '' || child != null);
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Colors.cyan.withAlpha(38),
          border: Border.all(color: Colors.cyan.withAlpha(128)),
          boxShadow: [
            BoxShadow(color: Colors.cyan.withAlpha(128), blurRadius: 10, spreadRadius: 2),
          ],
        ),
        child: child ??
            Text(
              text,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
      ),
    );
  }
}

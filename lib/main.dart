import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const PacmanApp());
}

class PacmanApp extends StatelessWidget {
  const PacmanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pacman Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const GamePage(),
    );
  }
}

enum Direction { up, down, left, right, none }

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const int rows = 20;
  static const int columns = 11;
  static const double step = 1.0;

  int pacmanPos = 170;
  Direction direction = Direction.none;
  Direction nextDirection = Direction.none;
  int score = 0;
  bool gameStarted = false;

  List<int> food = [];
  List<int> barriers = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10,
    11, 21, 22, 32, 33, 43, 44, 54, 55, 65, 66, 76, 77, 87, 88, 98, 99, 109,
    110, 120, 121, 131, 132, 142, 143, 153, 154, 164, 165, 175, 176, 186, 187, 197,
    198, 208, 209, 219,
    210, 211, 212, 213, 214, 215, 216, 217, 218,
    // Custom Maze
    24, 25, 26, 28, 29, 30,
    46, 47, 48, 50, 51, 52,
    78, 79, 80, 81, 82, 83, 84,
    101, 102, 103, 105, 106, 107,
    123, 124, 126, 127, 129, 130,
    145, 146, 147, 148, 149, 151,
    167, 168, 170, 171, 173,
    189, 190, 191, 192, 193, 195,
  ];

  int ghostPos = 35;
  Direction ghostDirection = Direction.left;

  Timer? timer;

  @override
  void initState() {
    super.initState();
    resetGame();
  }

  void resetGame() {
    food.clear();
    for (int i = 0; i < rows * columns; i++) {
      if (!barriers.contains(i)) {
        food.add(i);
      }
    }
    pacmanPos = 170;
    ghostPos = 35;
    direction = Direction.none;
    nextDirection = Direction.none;
    score = 0;
    gameStarted = false;
    timer?.cancel();
  }

  void startGame() {
    if (gameStarted) return;
    gameStarted = true;
    timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      movePacman();
      moveGhost();
      if (pacmanPos == ghostPos) {
        gameOver();
      }
      if (food.isEmpty) {
        win();
      }
    });
  }

  void movePacman() {
    setState(() {
      // Try to change to nextDirection if possible
      if (canMove(pacmanPos, nextDirection)) {
        direction = nextDirection;
      }

      if (canMove(pacmanPos, direction)) {
        switch (direction) {
          case Direction.up: pacmanPos -= columns; break;
          case Direction.down: pacmanPos += columns; break;
          case Direction.left: pacmanPos -= 1; break;
          case Direction.right: pacmanPos += 1; break;
          case Direction.none: break;
        }
      }

      if (food.contains(pacmanPos)) {
        food.remove(pacmanPos);
        score++;
      }
    });
  }

  void moveGhost() {
    List<Direction> possibilities = [Direction.up, Direction.down, Direction.left, Direction.right];
    possibilities.shuffle();
    
    // Simple AI: Try to get closer to Pacman
    Direction bestDir = ghostDirection;
    double minDist = 1000;

    for (var dir in possibilities) {
      if (canMove(ghostPos, dir)) {
        int nextPos = getNextPos(ghostPos, dir);
        double dist = getDistance(nextPos, pacmanPos);
        if (dist < minDist) {
          minDist = dist;
          bestDir = dir;
        }
      }
    }
    
    setState(() {
      ghostDirection = bestDir;
      ghostPos = getNextPos(ghostPos, ghostDirection);
    });
  }

  double getDistance(int p1, int p2) {
    int x1 = p1 % columns;
    int y1 = p1 ~/ columns;
    int x2 = p2 % columns;
    int y2 = p2 ~/ columns;
    return sqrt(pow(x1 - x2, 2) + pow(y1 - y2, 2));
  }

  int getNextPos(int pos, Direction dir) {
    switch (dir) {
      case Direction.up: return pos - columns;
      case Direction.down: return pos + columns;
      case Direction.left: return pos - 1;
      case Direction.right: return pos + 1;
      case Direction.none: return pos;
    }
  }

  bool canMove(int pos, Direction dir) {
    if (dir == Direction.none) return false;
    int next = getNextPos(pos, dir);
    if (next < 0 || next >= rows * columns) return false;
    if (barriers.contains(next)) return false;
    
    // Boundary checks for left/right wrap-around prevention (if not implemented)
    if (dir == Direction.left && pos % columns == 0) return false;
    if (dir == Direction.right && pos % columns == columns - 1) return false;
    
    return true;
  }

  void gameOver() {
    timer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("GAME OVER"),
        content: Text("Score: $score"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                resetGame();
              });
            },
            child: const Text("Restart"),
          )
        ],
      ),
    );
  }

  void win() {
    timer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("YOU WIN!"),
        content: Text("Score: $score"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                resetGame();
              });
            },
            child: const Text("Play Again"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: GestureDetector(
              onVerticalDragUpdate: (details) {
                if (details.delta.dy < 0) nextDirection = Direction.up;
                else if (details.delta.dy > 0) nextDirection = Direction.down;
              },
              onHorizontalDragUpdate: (details) {
                if (details.delta.dx < 0) nextDirection = Direction.left;
                else if (details.delta.dx > 0) nextDirection = Direction.right;
              },
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows * columns,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                ),
                itemBuilder: (context, index) {
                  if (pacmanPos == index) {
                    return Container(
                      margin: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.yellow,
                        shape: BoxShape.circle,
                      ),
                    );
                  } else if (ghostPos == index) {
                    return Container(
                      margin: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    );
                  } else if (barriers.contains(index)) {
                    return Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: Colors.blue[900],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  } else if (food.contains(index)) {
                    return Center(
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  } else {
                    return const SizedBox.shrink();
                  }
                },
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Score: $score",
                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                  ),
                  if (!gameStarted)
                    ElevatedButton(
                      onPressed: startGame,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.yellow, foregroundColor: Colors.black),
                      child: const Text("START"),
                    ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

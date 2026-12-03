import 'dart:async';

import 'package:bishop/bishop.dart' hide Move;
import 'package:flutter/material.dart';
import 'package:flutter_chess/constants.dart';
import 'package:flutter_chess/helper/helper_methods.dart';
import 'package:flutter_chess/helper/uci_commands.dart';
import 'package:flutter_chess/models/user_model.dart';
import 'package:flutter_chess/providers/authentication_provider.dart';
import 'package:flutter_chess/providers/game_provider.dart';
import 'package:flutter_chess/service/assets_manager.dart';
import 'package:provider/provider.dart';
import 'package:squares/squares.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:stockfish/stockfish.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  Stockfish? stockfish;
  StreamSubscription<String>? _stockfishSubscription;

  void startNewGame() {
    final gameProvider = context.read<GameProvider>();
    if (gameProvider.vsComputer) {
      gameProvider.setAiThinking(false);
      gameProvider.resetGame(newGame: true);
      gameProvider.setWhitesTime(gameProvider.savedWhitesTime);
      gameProvider.setBlacksTime(gameProvider.savedBlacksTime);
      gameProvider.setPlayWhitesTimer(value: true);
      gameProvider.setPlayBlacksTimer(value: true);
      letOtherPlayerPlayFirst();
    } else {
      gameProvider.whitesTimer?.cancel();
      gameProvider.blacksTimer?.cancel();
      gameProvider.gameStreamSubscription?.cancel();
      gameProvider.isPlayingStreamSubscription?.cancel();
      gameProvider.setWaitingText();
      Navigator.pushNamedAndRemoveUntil(
        context,
        Constants.gameTimeScreen,
        (route) => route.isFirst,
      );
    }
  }

 @override
  void initState() {
    super.initState();
    final gameProvider = context.read<GameProvider>();
    gameProvider.setAiThinking(false);
    gameProvider.setPlayWhitesTimer(value: true);
    gameProvider.setPlayBlacksTimer(value: true);
    gameProvider.resetGame(newGame: false);

    if (gameProvider.vsComputer) {
      _initStockfish();
    }

    if (mounted) {
      letOtherPlayerPlayFirst();
    }
  }

Future<void> _initStockfish() async {
    for (int attempt = 0; attempt < 10; attempt++) {
      try {
        stockfish = Stockfish();
        break;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }

    if (stockfish != null) {
      _stockfishSubscription?.cancel();
      _stockfishSubscription = stockfish!.stdout.listen(_onStockfishOutput);
    }
  }

  void _onStockfishOutput(String event) {
    if (!mounted || !event.contains(UCIcommands.bestMove)) return;

    final gameProvider = context.read<GameProvider>();
    if (gameProvider.game.gameOver) return;

    final bestMove = event.split(' ')[1];
    if (bestMove == '(none)') {
      gameProvider.setAiThinking(false);
      return;
    }

    gameProvider.makeStringMove(bestMove);
    gameProvider.setAiThinking(false);
    gameProvider.setSquaresState().whenComplete(() {
      if (gameProvider.player == Squares.white) {
        if (gameProvider.playWhitesTimer) {
          gameProvider.pauseBlacksTimer();
          startTimer(isWhiteTimer: true, onNewGame: startNewGame);
          gameProvider.setPlayWhitesTimer(value: false);
        }
      } else {
        if (gameProvider.playBlacksTimer) {
          gameProvider.pauseWhitesTimer();
          startTimer(isWhiteTimer: false, onNewGame: startNewGame);
          gameProvider.setPlayBlacksTimer(value: false);
        }
      }
      checkGameOverListener();
    });
  }

  @override
  void dispose() {
    _stockfishSubscription?.cancel();
    try {
      stockfish?.dispose();
    } catch (_) {}
    stockfish = null;
    super.dispose();
  }

  void letOtherPlayerPlayFirst() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final gameProvider = context.read<GameProvider>();

      if (gameProvider.vsComputer) {
        if (gameProvider.state.state == PlayState.theirTurn &&
            !gameProvider.aiThinking) {
          await _triggerStockfishMove(gameProvider);
        }
      } else {
        final userModel = context.read<AuthenticationProvider>().userModel;
        gameProvider.listenForGameChanges(
          context: context,
          userModel: userModel!,
          onNewGame: startNewGame,
        );
      }
    });
  }

  Future<void> _triggerStockfishMove(GameProvider gameProvider) async {
    gameProvider.setAiThinking(true);
    await waitUntilReady();

    if (stockfish == null || stockfish!.state.value != StockfishState.ready) {
      gameProvider.setAiThinking(false);
      return;
    }

    stockfish!.stdin =
        '${UCIcommands.position} ${gameProvider.getPositionFen()}';
    stockfish!.stdin =
        '${UCIcommands.goMoveTime} ${gameProvider.gameLevel * 1000}';
  }

  void _onMove(Move move) async {
    final gameProvider = context.read<GameProvider>();
    bool result = gameProvider.makeSquaresMove(move);
    if (!result) return;

    await gameProvider.setSquaresState();

    if (gameProvider.player == Squares.white) {
      if (gameProvider.vsComputer) {
        gameProvider.pauseWhitesTimer();
        startTimer(isWhiteTimer: false, onNewGame: startNewGame);
        await gameProvider.setPlayWhitesTimer(value: true);
      } else {
        await gameProvider.playMoveAndSaveToFirestore(
          context: context,
          move: move,
          isWhitesMove: true,
        );
      }
    } else {
      if (gameProvider.vsComputer) {
        gameProvider.pauseBlacksTimer();
        startTimer(isWhiteTimer: true, onNewGame: startNewGame);
        await gameProvider.setPlayBlacksTimer(value: true);
      } else {
        await gameProvider.playMoveAndSaveToFirestore(
          context: context,
          move: move,
          isWhitesMove: false,
        );
      }
    }

  if (gameProvider.vsComputer &&
        !gameProvider.game.gameOver &&
        gameProvider.state.state == PlayState.theirTurn &&
        !gameProvider.aiThinking) {
      await _triggerStockfishMove(gameProvider);
    }

    await Future.delayed(const Duration(milliseconds: 500));
    checkGameOverListener();
  }

  Future<void> waitUntilReady() async {
    int waited = 0;
    while ((stockfish == null ||
            stockfish!.state.value != StockfishState.ready) &&
        waited < 5000) {
      await Future.delayed(const Duration(milliseconds: 200));
      waited += 200;
    }
  }

  void checkGameOverListener() {
    if (!mounted) return;
    final gameProvider = context.read<GameProvider>();
    gameProvider.gameOverListener(
      context: context,
      stockfish: stockfish,
      onNewGame: startNewGame,
    );
  }

  void startTimer({required bool isWhiteTimer, required Function onNewGame}) {
    final gameProvider = context.read<GameProvider>();
    if (isWhiteTimer) {
      gameProvider.startWhitesTimer(
        context: context,
        stockfish: stockfish,
        onNewGame: startNewGame,
      );
    } else {
      gameProvider.startBlacksTimer(
        context: context,
        stockfish: stockfish,
        onNewGame: startNewGame,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameProvider = context.read<GameProvider>();
    final userModel = context.read<AuthenticationProvider>().userModel;
    return PopScope(
      canPop: false,
      onPopInvoked: (didpop) async {
        if (didpop) return;
        bool? leave = await _showExitConfirmDialog(context);
        if (leave != null && leave) {
          // 1. Stop Stockfish calculation safely (dispose runs in @override dispose)
          try {
            if (stockfish != null &&
                stockfish!.state.value == StockfishState.ready) {
              stockfish!.stdin = UCIcommands.stop;
            }
          } catch (_) {}

          // 2. Stop local timers and stream
          gameProvider.whitesTimer?.cancel();
          gameProvider.blacksTimer?.cancel();
          gameProvider.gameStreamSubscription?.cancel();

          // 3. If multiplayer, delete lobby game & mark running game over so opponent wins
          if (!gameProvider.vsComputer && gameProvider.gameId.isNotEmpty) {
            if (gameProvider.gameCreatorUid.isNotEmpty) {
              await gameProvider.firebaseFirestore
                  .collection(Constants.availableGames)
                  .doc(gameProvider.gameCreatorUid)
                  .delete();
            }

            final String winnerId =
                gameProvider.gameCreatorUid == userModel!.uid
                    ? gameProvider.userId
                    : gameProvider.gameCreatorUid;

            await gameProvider.firebaseFirestore
                .collection(Constants.runningGames)
                .doc(gameProvider.gameId)
                .collection(Constants.game)
                .doc(gameProvider.gameId)
                .update({
              Constants.isGameOver: true,
              Constants.winnerId: winnerId,
            });
          }

          if (!context.mounted) return;
          Navigator.pushNamedAndRemoveUntil(
            context,
            Constants.homeScreen,
            (route) => false,
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.greenAccent,
          title: const Text(
            'Flutter Chess',
            style: TextStyle(color: Colors.white),
          ),
          actions: [
            const SizedBox(height: 32),
            IconButton(
              onPressed: () {
                gameProvider.resetGame(newGame: false);
              },
              icon: const Icon(
                Icons.start,
                color: Colors.white,
              ),
            ),
            IconButton(
              onPressed: () {
                gameProvider.flipTheBoard();
              },
              icon: const Icon(
                Icons.rotate_left,
                color: Colors.white,
              ),
            ),
          ],
        ),
        body: Consumer<GameProvider>(
          builder: (context, gameProvider, child) {
            String whitesTimer = getTimerToDisplay(
              gameProvider: gameProvider,
              isUser: true,
            );
            String blacksTimer = getTimerToDisplay(
              gameProvider: gameProvider,
              isUser: false,
            );

            return Column(
              children: [
                showOpponentsData(
                  gameProvider: gameProvider,
                  userModel: userModel!,
                  timeToShow: blacksTimer,
                ),
                gameProvider.vsComputer
                    ? Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: BoardController(
                          state: gameProvider.flipBoard
                              ? gameProvider.state.board.flipped()
                              : gameProvider.state.board,
                          playState: gameProvider.state.state,
                          pieceSet: PieceSet.merida(),
                          theme: BoardTheme.brown,
                          moves: gameProvider.state.moves,
                          onMove: _onMove,
                          onPremove: _onMove,
                          markerTheme: MarkerTheme(
                            empty: MarkerTheme.dot,
                            piece: MarkerTheme.corners(),
                          ),
                          promotionBehaviour: PromotionBehaviour.autoPremove,
                        ),
                      )
                    : buildChessBoard(
                        gameProvider: gameProvider,
                        userModel: userModel,
                      ),
                ListTile(
                  leading: userModel.image == ''
                      ? CircleAvatar(
                          radius: 25,
                          backgroundImage: AssetImage(AssetsManager.userIcon),
                        )
                      : CircleAvatar(
                          radius: 25,
                          backgroundImage: NetworkImage(userModel.image),
                        ),
                  title: Text(userModel.name),
                  subtitle: Text('Rating: ${userModel.playerRating}'),
                  trailing: Text(
                    whitesTimer,
                    style: const TextStyle(fontSize: 16),
                  ),
                )
              ],
            );
          },
        ),
      ),
    );
  }

  Widget buildChessBoard({
    required GameProvider gameProvider,
    required UserModel userModel,
  }) {
    bool isOurTurn = gameProvider.isWhitesTurn ==
        (gameProvider.gameCreatorUid == userModel.uid);

    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: BoardController(
        state: getState(gameProvider: gameProvider),
        playState: isOurTurn ? PlayState.ourTurn : PlayState.theirTurn,
        pieceSet: PieceSet.merida(),
        theme: BoardTheme.brown,
        moves: gameProvider.state.moves,
        onMove: _onMove,
        onPremove: _onMove,
        markerTheme: MarkerTheme(
          empty: MarkerTheme.dot,
          piece: MarkerTheme.corners(),
        ),
        promotionBehaviour: PromotionBehaviour.autoPremove,
      ),
    );
  }

  getState({required GameProvider gameProvider}) {
    if (gameProvider.flipBoard) {
      return gameProvider.state.board.flipped();
    } else {
      return gameProvider.state.board;
    }
  }

  Widget showOpponentsData({
    required GameProvider gameProvider,
    required UserModel userModel,
    required String timeToShow,
  }) {
    if (gameProvider.vsComputer) {
      return ListTile(
        leading: CircleAvatar(
          radius: 25,
          backgroundImage: AssetImage(AssetsManager.stockfishIcon),
        ),
        title: const Text('Stockfish'),
        subtitle: Text('Rating: ${gameProvider.gameLevel * 1000}'),
        trailing: Text(
          timeToShow,
          style: const TextStyle(fontSize: 16),
        ),
      );
    } else {
      if (gameProvider.gameCreatorUid == userModel.uid) {
        return ListTile(
          leading: gameProvider.userPhoto == ''
              ? CircleAvatar(
                  radius: 25,
                  backgroundImage: AssetImage(AssetsManager.userIcon),
                )
              : CircleAvatar(
                  radius: 25,
                  backgroundImage: NetworkImage(gameProvider.userPhoto),
                ),
          title: Text(gameProvider.userName),
          subtitle: Text('Rating: ${gameProvider.userRating}'),
          trailing: Text(
            timeToShow,
            style: const TextStyle(fontSize: 16),
          ),
        );
      } else {
        return ListTile(
          leading: gameProvider.gameCreatorPhoto == ''
              ? CircleAvatar(
                  radius: 25,
                  backgroundImage: AssetImage(AssetsManager.userIcon),
                )
              : CircleAvatar(
                  radius: 25,
                  backgroundImage: NetworkImage(gameProvider.gameCreatorPhoto),
                ),
          title: Text(gameProvider.gameCreatorName),
          subtitle: Text('Rating: ${gameProvider.gameCreatorRating}'),
          trailing: Text(
            timeToShow,
            style: const TextStyle(fontSize: 16),
          ),
        );
      }
    }
  }

  Future<bool?> _showExitConfirmDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Leave Game?',
          textAlign: TextAlign.center,
        ),
        content: const Text(
          'Are you sure you want to leave this game?',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(true);
            },
            child: const Text('yes'),
          ),
        ],
      ),
    );
  }
}
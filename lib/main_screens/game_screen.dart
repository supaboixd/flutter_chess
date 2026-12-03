import 'package:flutter/material.dart';
import 'dart:math';
import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_chess/constants.dart';
import 'package:flutter_chess/helper/helper_methods.dart';
import 'package:flutter_chess/helper/uci_commands.dart';
import 'package:flutter_chess/providers/game_provider.dart';
import 'package:flutter_chess/service/assets_manager.dart';
import 'package:provider/provider.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';
import 'package:stockfish/stockfish.dart';

class GameScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late Stockfish stockfish;



  @override
  void initState() {
    stockfish=Stockfish();
     final gameProvider=context.read<GameProvider>();
     gameProvider.resetGame(newGame: false);

     if(mounted){
      letOtherPlayerPlayFirst();
     }
    super.initState();
  }

@override
  void dispose() {
    stockfish.dispose();
    super.dispose();
  }
  void letOtherPlayerPlayFirst(){
    //wait for widget to rebuild
    WidgetsBinding.instance.addPostFrameCallback((_)async{
      final gameProvider=context.read<GameProvider>();

      if(gameProvider.vsComputer){
               if (gameProvider.state.state == PlayState.theirTurn && !gameProvider.aiThinking) {
      gameProvider.setAiThinking(true);
      //wait until stockfish is ready
    await waitUntilReady();

    //get the current position of the board
    stockfish.stdin='${UCIcommands.position} ${gameProvider.getPositionFen()}';
    
    //set stockfish level
    stockfish.stdin='${UCIcommands.goMoveTime} ${gameProvider.gameLevel * 1000}';

    stockfish.stdout.listen((event){
      if(event.contains(UCIcommands.bestMove)){
        final bestMove=event.split(' ')[1];
        gameProvider.makeStringMove(bestMove);
        gameProvider.setAiThinking(false);
        gameProvider.setSquaresState().whenComplete((){
          if(gameProvider.player==Squares.white){

            //check if we can play white timer
            if(gameProvider.playWhitesTimer){
            //pause timer for black
            gameProvider.pauseBlacksTimer();
            startTimer(isWhiteTimer: true, onNewGame: (){});
            gameProvider.setPlayWhitesTimer(value: false);
            }

          }else{

            if(gameProvider.playBlacksTimer){
            //pause timer for white
            gameProvider.pauseWhitesTimer();
            startTimer(isWhiteTimer: false, onNewGame: (){});
            gameProvider.setPlayBlacksTimer(value: false);
            
            }
          }
        });
      }
    });
    }

      }else{
        //listen for game changes in firestore
      }


    });
  }

  void _onMove(Move move) async {
    final gameProvider=context.read<GameProvider>();
    bool result = gameProvider.makeSquaresMove(move);
    if (result) {
      gameProvider.setSquaresState().whenComplete((){

        if(gameProvider.player==Squares.white){
          //pause timer for white
        gameProvider.pauseWhitesTimer();

        startTimer(isWhiteTimer: false, onNewGame: (){},);

      //set bool flag to true so that we don't run this code again until "true"
        gameProvider.setPlayWhitesTimer(value: true);

        }else{
          //pause timer for black
        gameProvider.pauseBlacksTimer();

        startTimer(isWhiteTimer: true, onNewGame: (){},);

        //set bool flag to true so that we don't run this code again until "true"
      gameProvider.setPlayBlacksTimer(value: true);

        }

        
      });
      
    }
    if (gameProvider.state.state == PlayState.theirTurn && !gameProvider.aiThinking) {
      gameProvider.setAiThinking(true);
      //wait until stockfish is ready
    await waitUntilReady();

    //get the current position of the board
    stockfish.stdin='${UCIcommands.position} ${gameProvider.getPositionFen()}';
    
    //set stockfish level
    stockfish.stdin='${UCIcommands.goMoveTime} ${gameProvider.gameLevel * 1000}';

    stockfish.stdout.listen((event){
      if(event.contains(UCIcommands.bestMove)){
        final bestMove=event.split(' ')[1];
        gameProvider.makeStringMove(bestMove);
        gameProvider.setAiThinking(false);
        gameProvider.setSquaresState().whenComplete((){
          if(gameProvider.player==Squares.white){

            //check if we can play white timer
            if(gameProvider.playWhitesTimer){
            //pause timer for black
            gameProvider.pauseBlacksTimer();
            startTimer(isWhiteTimer: true, onNewGame: (){});
            gameProvider.setPlayWhitesTimer(value: false);
            
            }

          }else{

            if(gameProvider.playWhitesTimer){
            //pause timer for white
            gameProvider.pauseWhitesTimer();
            startTimer(isWhiteTimer: false, onNewGame: (){});
            gameProvider.setPlayBlacksTimer(value: false);
            
            }
          }
        });
      }
    });
    }

    await Future.delayed(const Duration(seconds:1));
     //listen if its gameover
    checkGameOverListener();
  }

  Future<void>waitUntilReady()async{
    while(stockfish.state.value!=StockfishState.ready){
      await Future.delayed(const Duration(seconds: 1));
    }
  }



 
  void checkGameOverListener(){
    final gameProvider=context.read<GameProvider>();
    gameProvider.gameOverListener(
      context: context,
      stockfish: stockfish,
     onNewGame: (){
      //start new game
    },
    );
  }

void startTimer({required bool isWhiteTimer, required Function onNewGame,}){
  final gameProvider=context.read<GameProvider>();
  if(isWhiteTimer){
    //start timer for white
    gameProvider.startWhitesTimer(context: context,
    stockfish: stockfish,
     onNewGame: onNewGame,);
  } else{
    //start timer for black
    gameProvider.startBlacksTimer(context: context,
    stockfish: stockfish,
     onNewGame: onNewGame,);
  }
}

  
  @override
  Widget build(BuildContext context) {
    final gameProvider= context.read<GameProvider>();
    return PopScope(
      canPop: false,
      onPopInvoked: (didpop)async{
        if(didpop) return;
      bool? leave=await  _showExitConfirmDialog(context);
      if(leave != null && leave){
        stockfish.stdin=UCIcommands.stop;
        await Future.delayed(const Duration(milliseconds: 200)).whenComplete((){
                  //if the user confirms, navigate to home screen
        Navigator.pushNamedAndRemoveUntil(context, 
        Constants.homeScreen, (route)=>false);
        });
      }

        
      },
      child: Scaffold(
        appBar: AppBar(
        //   leading: IconButton(icon: Icon(Icons.arrow_back, color: Colors.white,), 
        //   onPressed: (){
      
        //     //show dialog TODO if sure
        //     Navigator.pop(context);
        //   },),
          backgroundColor: Colors.greenAccent,
          title: Text('Flutter Chess', style: TextStyle(color: Colors.white),),
          actions: [
                        const SizedBox(height: 32),
              IconButton(
                onPressed: (){
                 
                  gameProvider.resetGame(newGame: false);
                },
                icon: const Icon(Icons.start, color: Colors.white,),
              ),
              IconButton(
                onPressed: (){
                  gameProvider.flipTheBoard();
                },
                icon: const Icon(Icons.rotate_left,color: Colors.white,),
              ),
          ]),
          body: Consumer<GameProvider>(
            builder: (context, gameProvider, child){
                String whitesTimer =
             getTimerToDisplay(gameProvider: gameProvider, isUser: true,);
               String blacksTimer =
             getTimerToDisplay(gameProvider: gameProvider, isUser: false);
      
      
              return
              Column(
              //mainAxisAlignment: MainAxisAlignment.center,
              children: [
            
                //Opponent data
                ListTile(
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundImage: AssetImage(AssetsManager.stockfishIcon),
                  ),
                  title: const Text('Stockfish'),
                  subtitle:  const Text('Rating: 3000'),
                  trailing: Text(blacksTimer, style:const TextStyle(fontSize: 16),),
                ),
            
            
                Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: BoardController(
                    state: gameProvider.flipBoard ? gameProvider.state.board.flipped() : gameProvider.state.board,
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
                ),
            
                //User data
                ListTile(
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundImage: AssetImage(AssetsManager.userIcon),
                  ),
                  title: const Text('User67'),
                  subtitle:  const Text('Rating: 1200'),
                  trailing: Text(whitesTimer,
                  style: const TextStyle(fontSize: 16),
                  ),
      
                ),
            
            
            
            
              ],
            );
            },
          ),
      
      
      ),
    );
  }

  Future<bool?> _showExitConfirmDialog(BuildContext context)async {
    return showDialog<bool>(
      context: context,
       builder: (context)=>AlertDialog(
        title:const Text('Leave Game?', textAlign: TextAlign.center,),
        content:const Text('Are you sure you want to leave this game?',textAlign: TextAlign.center,),
        actions: [
          TextButton(onPressed: (){
            Navigator.of(context).pop(false);
          }, child:const Text('Cancel'), ),

            TextButton(onPressed: (){
            Navigator.of(context).pop(true);
          }, child:const Text('yes'), ),
        ],
       ));
  }
}
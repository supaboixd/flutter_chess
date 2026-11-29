import 'package:flutter/material.dart';
import 'dart:math';
import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_chess/helper/helper_methods.dart';
import 'package:flutter_chess/providers/game_provider.dart';
import 'package:flutter_chess/service/assets_manager.dart';
import 'package:provider/provider.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';

class GameScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {


  @override
  void initState() {
     final gameProvider=context.read<GameProvider>();
     gameProvider.resetGame(newGame: false);

     if(mounted){
      letOtherPlayerPlayFirst();
     }
    super.initState();
  }


  void letOtherPlayerPlayFirst(){
    //wait for widget to rebuild
    WidgetsBinding.instance.addPostFrameCallback((_)async{
      final gameProvider=context.read<GameProvider>();
      if (gameProvider.state.state == PlayState.theirTurn && !gameProvider.aiThinking) {
      gameProvider.setAiThinking(true);
      await Future.delayed(
          Duration(milliseconds: Random().nextInt(4750) + 250));
      gameProvider.makeRandomMove();
      gameProvider.setAiThinking(false);
       gameProvider.setSquaresState().whenComplete((){
        //pause timer for white
        gameProvider.pauseWhitesTimer();

        startTimer(isWhiteTimer: false, onNewGame: (){},);
      });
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

        }else{
          //pause timer for black
        gameProvider.pauseBlacksTimer();

        startTimer(isWhiteTimer: true, onNewGame: (){},);
        }

        
      });
    }
    if (gameProvider.state.state == PlayState.theirTurn && !gameProvider.aiThinking) {
      gameProvider.setAiThinking(true);
      await Future.delayed(
          Duration(milliseconds: Random().nextInt(4750) + 250));
      gameProvider.makeRandomMove();
      gameProvider.setAiThinking(false);
       gameProvider.setSquaresState().whenComplete((){

         if(gameProvider.player==Squares.white){
           //pause timer for white
        gameProvider.pauseBlacksTimer();

        startTimer(isWhiteTimer: true, onNewGame: (){},);

         }else{
           //pause timer for black
        gameProvider.pauseWhitesTimer();

        startTimer(isWhiteTimer: false, onNewGame: (){},);

         }
       
      });
    }
  }

void startTimer({required bool isWhiteTimer, required Function onNewGame,}){
  final gameProvider=context.read<GameProvider>();
  if(isWhiteTimer){
    //start timer for white
    gameProvider.startWhitesTimer(context: context, onNewGame: onNewGame,);
  } else{
    //start timer for black
    gameProvider.startBlacksTimer(context: context, onNewGame: onNewGame,);
  }
}

  
  @override
  Widget build(BuildContext context) {
    final gameProvider= context.read<GameProvider>();

    print('whitesTime : ${gameProvider.whitesTime}');
    print('blacksTime : ${gameProvider.blacksTime}');
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: Icon(Icons.arrow_back, color: Colors.white,), 
        onPressed: (){

          //show dialog TODO if sure
          Navigator.pop(context);
        },),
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


    );
  }
}
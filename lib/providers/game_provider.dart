import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_chess/constants.dart';
import 'package:flutter_chess/helper/uci_commands.dart';
import 'package:flutter_chess/models/game_model.dart';
import 'package:flutter_chess/models/user_model.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';
import 'package:stockfish/stockfish.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class GameProvider extends ChangeNotifier{
  late bishop.Game _game=bishop.Game(variant: bishop.Variant.standard());
  late SquaresState _state=SquaresState.initial(0);
  bool _aiThinking = false;
  bool _flipBoard = false;
  bool _vsComputer = false;
  bool _isLoading = false;
  bool _playWhitesTimer=true;
  bool _playBlacksTimer=true;
  int _gameLevel = 1; 
  int _player = Squares.white;
  int _incrementalValue = 0;
  Timer ? _whitesTimer;
  Timer ? _blacksTimer;
  int _whitesScore = 0;
  int _blacksScore = 0;

  PlayerColor _playerColor = PlayerColor.white;
  GameDifficulty _gameDifficulty = GameDifficulty.easy;

  String _gameId='';

  String get gameId=>_gameId;

  Duration _whitesTime = Duration.zero;
  Duration _blacksTime = Duration.zero;

  // Saved time
   Duration _savedWhitesTime = Duration.zero;
   Duration _savedBlacksTime = Duration.zero;

   bool get playWhitesTimer=>_playWhitesTimer;
   bool get playBlacksTimer=>_playBlacksTimer;

   int get whitesScore=>_whitesScore;
   int get blacksScore=>_blacksScore;

   Timer? get whitesTimer=>_whitesTimer; 
   Timer? get blacksTimer=>_blacksTimer;

   bishop.Game get game=>_game;
    SquaresState get state=>_state;
    bool get aiThinking => _aiThinking;
    bool get flipBoard => _flipBoard;


  int get incrementalValue => _incrementalValue;
   int get gameLevel => _gameLevel;
   GameDifficulty get gameDifficulty =>_gameDifficulty;

   int get player => _player;
   PlayerColor get playerColor => _playerColor;

   Duration get whitesTime => _whitesTime;
   Duration get blacksTime => _blacksTime;

   Duration get savedWhitesTime => _savedWhitesTime;
   Duration get savedBlacksTime => _savedBlacksTime;


//get method
  bool get vsComputer => _vsComputer;
  bool get isLoading => _isLoading;


  final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;
  final SupabaseClient supabase = Supabase.instance.client;




  //set play whitestimer
  Future<void>setPlayWhitesTimer({required bool value})async{
    _playWhitesTimer=value;
    notifyListeners();
  }


 //set play whitestimer
  Future<void>setPlayBlacksTimer({required bool value})async{
    _playBlacksTimer=value;
    notifyListeners();
  }



//get position fen
getPositionFen(){
  return game.fen;
}



  //reset game
  void resetGame({required bool newGame}){
    if(newGame){
      //check if the player was white in the previous game
      //change the player
      if(_player==Squares.white){
        _player=Squares.black;
      }else{
        _player=Squares.white; 
      }
      notifyListeners();
    }
    //reset game
        _game = bishop.Game(variant: bishop.Variant.standard());
    _state = game.squaresState(_player);
  }


  //make square move
  bool makeSquaresMove(Move move) {
    bool result = game.makeSquaresMove(move);
    notifyListeners();
    return result;
  }

  //make string move
    bool makeStringMove(String bestMove) {
    bool result = game.makeMoveString(bestMove);
    notifyListeners();
    return result;
  }


  //set squares state

  Future <void> setSquaresState()async{
    _state = game.squaresState(player);
    notifyListeners();
  }


  //make random move

  void makeRandomMove(){
    _game.makeRandomMove();
    notifyListeners();
  }

  void flipTheBoard(){
    _flipBoard=!_flipBoard;
    notifyListeners();
  }

  void setAiThinking(bool value){
    _aiThinking=value;
    notifyListeners();
  }


  //set incremental value
  void setIncrementalValue({required int value}){
    _incrementalValue=value;
    notifyListeners();
  }

  //set vs computer
    void   setVsComputer ({required bool value}){
    _vsComputer = value;
    notifyListeners();
  }

  void setIsLoading({required bool value}){
    _isLoading = value;
    notifyListeners();
  }

  //set gametime
  Future<void>setGameTime({required String newSavedWhitesTime, required String newSavedBlacksTime,}) async{
    //save the times
    _savedWhitesTime = Duration(minutes: int.parse(newSavedWhitesTime));
    _savedBlacksTime = Duration(minutes: int.parse(newSavedBlacksTime));
    notifyListeners();
    //set times
    setWhitesTime(_savedWhitesTime);
    setBlacksTime(_savedBlacksTime);
  }

  void setWhitesTime(Duration time){
    _whitesTime = time;
    notifyListeners();
  }

  void setBlacksTime(Duration time){
    _blacksTime = time;
    notifyListeners();
  }

  //set playerColor
  void setPlayerColor({required int player}){
    _player = player;
    _playerColor = player == Squares.white ? PlayerColor.white : PlayerColor.black;
    notifyListeners();
  }

  //set difficulty
  void setGameDifficulty ({required int level}){
    _gameLevel = level;
    _gameDifficulty = level == 1 ? GameDifficulty.easy : level == 2 ? GameDifficulty.medium : GameDifficulty.hard;
    notifyListeners();
  }

  //pause whites timer
  void pauseWhitesTimer(){
    if(_whitesTimer!=null){
      _whitesTime+= Duration(seconds: _incrementalValue);
      _whitesTimer!.cancel();
      notifyListeners();
    }
  }

  //pause blacks timer
  void pauseBlacksTimer(){
    if(_blacksTimer!=null){
      _blacksTime+= Duration(seconds: _incrementalValue);
      _blacksTimer!.cancel();
      notifyListeners();
    }
  }

  //start black timer
  void startBlacksTimer({required BuildContext context,
  Stockfish? stockfish,
   required Function onNewGame, }){
    _blacksTimer = Timer.periodic(const Duration(seconds: 1),(_){
      _blacksTime=_blacksTime - const Duration(seconds: 1);
      notifyListeners();
      if(_blacksTime<=Duration.zero){
        //blacks timeout
        _blacksTimer!.cancel();
        notifyListeners();


        //game over dialog
        if (context.mounted){
          gameOverDialog(context: context,
          stockfish: stockfish,
           timeOut: true,
            whiteWon: true,
             onNewGame: onNewGame,);
        }
      }
    });
  }

    //start white timer
  void startWhitesTimer({required BuildContext context,
  Stockfish? stockfish,
   required Function onNewGame, }){
    _whitesTimer = Timer.periodic(const Duration(seconds: 1),(_){
      _whitesTime=_whitesTime - const Duration(seconds: 1);
      notifyListeners();
      if(_whitesTime<=Duration.zero){
        //whites timeout
        _whitesTimer!.cancel();
        notifyListeners();
        //game over dialog
        if (context.mounted){
          gameOverDialog(context: context,
          stockfish: stockfish,
           timeOut: true,
            whiteWon: false,
             onNewGame: onNewGame,);
        }
      }
    });
  }


void gameOverListener({required BuildContext context,
Stockfish? stockfish,
 required Function onNewGame,}){
  if(game.gameOver){
    //pause both timers
    pauseWhitesTimer();
    pauseBlacksTimer();
    if (context.mounted){
          gameOverDialog(context: context,
          stockfish: stockfish,
           timeOut: false,
            whiteWon: false,
             onNewGame: onNewGame,);
        }
  }
}



  //game over dialog
  void gameOverDialog({
    required BuildContext context,
    Stockfish? stockfish,
     required bool timeOut,
      required bool whiteWon,
       required Function onNewGame})
  {
       //stop stockfish engine
    if(stockfish!=null){
      stockfish.stdin=UCIcommands.stop;
    }


    String resultsToShow='';
    int whitesScoresToShow=0;
    int blacksScoresToShow=0;

    //check if its a timeout
    if(timeOut){
      //check who has won and increment the results accordingly
    if(whiteWon){
      resultsToShow= 'White won on time';
      whitesScoresToShow=_whitesScore+1;

    }else{
      resultsToShow= 'Black won on time';
      blacksScoresToShow=_blacksScore+1;
    }

    }else{
      //if its not a timeout
      resultsToShow=game.result!.readable;

      if(game.drawn){
        //game is a draw
        //1/2-1/2
        String whitesResults = game.result!.scoreString.split('-').first;
        String blacksResults = game.result!.scoreString.split('-').last;
        whitesScoresToShow=_whitesScore+=int.parse(whitesResults);
        blacksScoresToShow=_blacksScore+=int.parse(blacksResults);
      }else if(game.winner==0){
        //meaning white is the winner
        String whitesResults=game.result!.scoreString.split('-').first;
        whitesScoresToShow=_whitesScore+=int.parse(whitesResults);

      }else if(game.winner==1){
        //meaning black is the winner
        String blacksResults = game.result!.scoreString.split('-').last;
        blacksScoresToShow=_blacksScore+=int.parse(blacksResults);
      }else if(game.stalemate){
        whitesScoresToShow=whitesScore;
        blacksScoresToShow=blacksScore;

      }

    }

    showDialog(context: context,
    barrierDismissible: false,
     builder: (context)=>AlertDialog(
      title: Text('Game over\n $whitesScoresToShow - $blacksScoresToShow',
      textAlign: TextAlign.center,),
      content: Text(resultsToShow,textAlign: TextAlign.center,),
      actions: [
        TextButton(onPressed: (){
          Navigator.pop(context);
          //navigate to home screen
          Navigator.pushNamedAndRemoveUntil(
            context,
             Constants.homeScreen,
             (Route)=>false);
        }, 
        child: const Text('cancel', style: TextStyle(color: Colors.red),),),

      TextButton(onPressed: (){
          Navigator.pop(context);
          //reset the game
        }, 
        child: const Text('New Game',),),

      ],
     ),);

  }


  String _waitingText='';
  String get waitingText=>_waitingText;
  setWaitingText(){
    _waitingText='';
    notifyListeners();
  }

//Search for player
Future searchPlayer({
  required UserModel userModel,
  required Function()onSuccess,
  required Function(String)onFail,
})async{
  try{
    //get all available games
    final availableGames=await firebaseFirestore.collection(Constants.availableGames).get();

    //check if there are any available games
    if (availableGames.docs.isNotEmpty){
      final List<DocumentSnapshot>gamesList=availableGames.docs.where((element)=>element[Constants.isPlaying]==false).toList();

      //check if there are no games == where isPlaying == false
      if(gamesList.isEmpty){
        _waitingText=Constants.searchingPlayerText;
        notifyListeners();
        //create a new game
                createNewGameInFireStore(UserModel: UserModel, onSuccess: onSuccess, onFail: onFail,);
      }else{
         _waitingText=Constants.joiningGameText;
        notifyListeners();
        //join a game
        joinGame(game: gamesList.first, userModel: userModel, onSuccess: onSuccess, onFail: onFail,);
      }

    }else{
      //we do not have any games available - create a game
       _waitingText=Constants.searchingPlayerText;
        notifyListeners();
      createNewGameInFireStore(UserModel: UserModel, onSuccess: onSuccess, onFail: onFail);
    }

  }on FirebaseException catch(e){
    _isLoading=false;
    notifyListeners();
    onFail(e.toString());
  }
}

  //create a game
  void createNewGameInFireStore({required UserModel, required Function onSuccess, required Function (String) onFail,})async{

//create game id
_gameId=const Uuid().v4();
notifyListeners();
try{
  await firebaseFirestore.collection(Constants.availableGames).doc(UserModel.uid).set(
    {
      Constants.uid: '',
      Constants.name: '',
      Constants.photoUrl: '',
      Constants.gameCreatorUid: UserModel.uid,
      Constants.gameCreatorName: UserModel.name,
      Constants.gameCreatorImage: UserModel.image,
      Constants.isPlaying: false,
      Constants.gameId: gameId,
      Constants.dateCreated: DateTime.now().microsecondsSinceEpoch.toString(),
      Constants.whitesTime: _savedWhitesTime.toString(),
      Constants.blacksTime: _savedBlacksTime.toString(),
    }
  );
  onSuccess();
}on FirebaseException catch(e){
  onFail(e.toString());
}
  }

  String _gameCreatorUid='';
  String _gameCreatorName='';
  String _gameCreatorPhoto='';
  String _userId='';
  String _userName='';
  String _userPhoto='';


  String get gameCreatorUid=>_gameCreatorUid;
  String get gameCreatorName=>_gameCreatorName;
  String get gameCreatorPhoto=>_gameCreatorPhoto;
  String get userId=>_userId;
  String get userName=>_userName;
  String get userPhoto=>_userPhoto;



  //join game
  void joinGame({
    required DocumentSnapshot<Object ?> game,
    required UserModel userModel,
    required Function onSuccess,
    required Function (String) onFail,
  })async{
    try{
      //get our created game
      final myGame = await firebaseFirestore.collection(Constants.availableGames).doc(userModel.uid).get();


    //get data from the game we are joining
  _gameCreatorUid=game[Constants.gameCreatorUid];
  _gameCreatorName=game[Constants.gameCreatorName];
   _gameCreatorPhoto=game[Constants.gameCreatorImage];
    _userId=userModel.uid;
    _userName=userModel.name;
    _userPhoto=userModel.image;

    _gameId=game[Constants.gameId];
    notifyListeners();

    if(myGame.exists){
      //delete our created game since we are joining another game
      await myGame.reference.delete();
    }

    //initialize the gameModel
    final gameModel=GameModel(
      gameId: gameId,
     gameCreatorUid: _gameCreatorUid,
      userId: userId,
       positonFen: getPositionFen(),
       winnerId: '',
        whitesTime: game[Constants.whitesTime], 
        blacksTime: game[Constants.blacksTime],
         whitsCurrentMove: '',
          blacksCurrentMove: '',
           boardState: state.board.flipped().toString(), 
           playState: PlayState.ourTurn.name.toString(),
            isWhitesTurn: true,
             isGameOver: false, 
             squareState: state.player,
              moves: state.moves.toList(),);


              //create a game controller directory in firestore
              await firebaseFirestore.collection(Constants.runningGames).doc(gameId).collection(Constants.game).doc(gameId).set(gameModel.toMap());


              //create a new game directory in firestore
              await firebaseFirestore.collection(Constants.runningGames).doc(gameId).set({
                Constants.gameCreatorUid: gameCreatorUid,
                Constants.gameCreatorName: gameCreatorName,
                Constants.gameCreatorImage: gameCreatorPhoto,
                Constants.userId:userId,
                Constants.userImage:userPhoto,
                Constants.userName:userName,
                Constants.isPlaying:true,
                Constants.dateCreated:DateTime.now().microsecondsSinceEpoch.toString(),
                Constants.gameScore:'0-0',

              });

              //update game settings depending on the data of the game we are joining
              await setGameDataAndSettings(game: game, userModel: userModel);

           onSuccess();
    }on FirebaseException catch(e){
      onFail(e.toString());
    }
  }

  StreamSubscription? isPlayingStreamSubscription;

  //check if the other player has joined
  void checkIfOpponentJoined({
    required UserModel userModel,
    required Function() onSuccess,
  })async{
    // stream firestore if the player has joined
   isPlayingStreamSubscription = firebaseFirestore.collection(Constants.availableGames).doc(userModel.uid).snapshots().listen((event)async{
      //check if the game exists
      if(event.exists){

        final DocumentSnapshot game=event;

        //check if isPlaying == true
        if(game[Constants.isPlaying]){
          isPlayingStreamSubscription!.cancel();
          await Future.delayed(const Duration(milliseconds: 100));
              //get data from the game we are joining
  _gameCreatorUid=game[Constants.gameCreatorUid];
  _gameCreatorName=game[Constants.gameCreatorName];
   _gameCreatorPhoto=game[Constants.gameCreatorImage];
    _userId=game[Constants.uid];
    _userName=game[Constants.name];
    _userPhoto=game[Constants.photoUrl];

    setPlayerColor(player: 0);
    notifyListeners();
    onSuccess();
        }
      }
    });
  }

  //set game data and settings
  Future<void> setGameDataAndSettings({
    required DocumentSnapshot<Object?>game,
    required UserModel userModel,

  })async{
    //get reference to the game we are joining
    final opponentsGame = await firebaseFirestore.collection(Constants.availableGames).doc(game[Constants.gameCreatorUid]);

    //time
    List <String>whitesTimeParts = game[Constants.whitesTime].split(':');
    List <String>blacksTimeParts = game[Constants.blacksTime].split(':');

    int whitesGameTime= int.parse(whitesTimeParts[0])*60+int.parse(whitesTimeParts[1]);
    int blacksGameTime =  int.parse(blacksTimeParts[0])*60+int.parse(blacksTimeParts[1]);

    //set game time
    await setGameTime(newSavedWhitesTime: whitesGameTime.toString(), newSavedBlacksTime: blacksGameTime.toString());

    //update the created game in firestore
    await opponentsGame.update({
      Constants.isPlaying:true,
      Constants.uid: userModel.uid,
      Constants.name:userModel.name,
      Constants.photoUrl:userModel.image,
    });

    //set the player state
    setPlayerColor(player: 1);
    notifyListeners();
  }

}
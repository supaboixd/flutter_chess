import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_chess/providers/game_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:squares/squares.dart';

Widget buildGameType({required String label, String? gameTime, IconData? icon,required Function()onTap}){
  return InkWell(
    onTap: onTap,
    child: Card(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                   icon != null ? Icon(icon) : gameTime  ! == '60+0' ? const SizedBox.shrink(): Text(gameTime!),
                    const SizedBox(height: 10,),
                    Text(label, style: TextStyle(fontWeight: FontWeight.bold),)
                  ],
                ),
              ),
  );
}

String getTimerToDisplay({required GameProvider gameProvider, required bool isUser,}){

  String timer='';
  //check if is user
  if(isUser){
    if(gameProvider.player==Squares.white){
      timer=gameProvider.whitesTime.toString().substring(2, 7);
    }else{
      timer=gameProvider.blacksTime.toString().substring(2, 7);
    }

  }
  else{
    //other -AI/human
    if(gameProvider.player==Squares.white){
      timer=gameProvider.blacksTime.toString().substring(2, 7);
    }else{
      timer=gameProvider.whitesTime.toString().substring(2, 7);
    }
  }
  return timer;
}


final List<String> gameTimes = [
  'bullet 1+0',
    'bullet 2+1',
      'bullet 3+0',
        'blitz 3+2',
          'blitz 5+0',
            'blitz 5+3',
              'rapid 10+0',
              'rapid 10+5',
              'rapid 15+10',
              'Classical 30+0',
              'Classical 30+20',
              'Custom 60+0',


];

var textFormDecoration=InputDecoration(
             labelText: 'Enter your Password',
              hintText: 'Enter your Password',

              
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.lightBlue, width:1),
              borderRadius: BorderRadius.circular(8),),
              focusedBorder: OutlineInputBorder( 
                borderSide:  BorderSide(color: Colors.orangeAccent, width:1),
              borderRadius: BorderRadius.circular(8),),
              );


//pick an image
Future<File?> pickImage({required bool fromCamera, required Function(String)onFail,})async{
  File? fileImage;
  if(fromCamera){
    try{
      final takenPhoto = await ImagePicker().pickImage(source: ImageSource.camera);
      if(takenPhoto!=null){
        fileImage=File(takenPhoto.path);
      }
     }catch(e){
        onFail(e.toString());
      }
    }
    else{
          try{
      final choosenImage = await ImagePicker().pickImage(source: ImageSource.gallery);
      if(choosenImage!=null){
        fileImage=File(choosenImage.path);
      }
     }catch(e){
        onFail(e.toString());
      }
    }

    return fileImage;
  }

  //validate email method
  bool validateEmail(String email){
    //regular Expression for email validation
    final RegExp emailRegex=
    RegExp(r'^[\w-]+(\.[\w-]+)*@([\w-]+\.)+[a-zA-Z]{2,7}$');
    //check if email matches the regular expression
    return emailRegex.hasMatch(email);
  }
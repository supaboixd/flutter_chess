import 'package:flutter_chess/constants.dart';

class UserModel {
  String uid;
  String name;
  String email;
  String image;
  String createdAt;

  UserModel({
    required this.uid, required this.name, required this.image, required this.createdAt,required this.email,
  });

  Map<String, dynamic>toMap(){
    return{
      Constants.uid:uid,
      Constants.name:name,
      Constants.email:email,
      Constants.image:image,
      Constants.createdAt:createdAt,
    };
  }
  factory UserModel.fromMap(Map<String,dynamic>data){
    return UserModel(
      uid: data[Constants.uid]??'', 
      name: data[Constants.name]??'', 
       image:  data[Constants.image]??'', 
       createdAt: data[Constants.createdAt]??'', 
       email: data[Constants.email]??'', 
    );
  }
}
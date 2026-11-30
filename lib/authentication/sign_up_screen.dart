import 'package:flutter/material.dart';
import 'package:flutter_chess/constants.dart';
import 'package:flutter_chess/helper/helper_methods.dart';
import 'package:flutter_chess/service/assets_manager.dart';
import 'package:flutter_chess/widgets/main_auth_button.dart';
import 'package:flutter_chess/widgets/widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15,),
          child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Sign up ', style: TextStyle(fontSize: 34,fontWeight: FontWeight.bold,)
            ,),
            const SizedBox(
              height: 40,),
            Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.blue,
                  backgroundImage: AssetImage(AssetsManager.userIcon),
                ),

              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(color: Colors.greenAccent,
                  border: Border.all(width: 2,color: Colors.white),borderRadius: BorderRadius.circular(35),
                  
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: IconButton(
                      icon: Icon(Icons.camera_alt,color: Colors.white,),
                      onPressed: (){
                        //pick image from camera/gallery
                      },
                      
                      ),),
                )),

              ],
            ),


            const SizedBox(
              height: 40,),

                        TextFormField(
            decoration: textFormDecoration.copyWith(
              labelText: 'Enter your name',
              hintText: 'Enter your name',
            ),
          ),
                const SizedBox(
              height: 20,),
          TextFormField(
            decoration: textFormDecoration.copyWith(
              labelText: 'Enter your Email',
              hintText: 'Enter your Email',
            ),
          ),
                const SizedBox(
              height: 20,),

          
                    TextFormField(
            decoration: textFormDecoration.copyWith(
              labelText: 'Enter your Password',
              hintText: 'Enter your Password',),
              obscureText:true,
          ),
          const SizedBox(
            height: 20,
          ),
                          const SizedBox(
              height: 20,),

              MainAuthButton(label: 'Sign Up', 
              onPressed: (){
                //login the user with email and password
              },
               fontSize: 24.0),

               const SizedBox(
              height: 20,),
          const SizedBox(
              height: 40,),

          HaveAccountWidget(label: 'Have an account?', labelAction: 'Sign In', onPressed: (){
            Navigator.pop(context);
          },
          ),

          ],
                ),
        ),),
    );
  }
}
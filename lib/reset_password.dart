import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ResetPasswordPage extends StatefulWidget {

  final String email;

  ResetPasswordPage({required this.email});

  @override

  _ResetPasswordPageState createState() => _ResetPasswordPageState();

}

class _ResetPasswordPageState extends State<ResetPasswordPage> {

  final oldPasswordController = TextEditingController();

  final newPasswordController = TextEditingController();

  final confirmPasswordController = TextEditingController();

  bool hideOldPassword = true;

  bool hideNewPassword = true;

  bool hideConfirmPassword = true;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> resetPassword() async {

    if(newPasswordController.text != confirmPasswordController.text){

      ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(content: Text("Passwords do not match"))

      );

      return;

    }

    try {

      User? user = _auth.currentUser;

      AuthCredential credential = EmailAuthProvider.credential(

        email: widget.email,

        password: oldPasswordController.text,

      );

      await user!.reauthenticateWithCredential(credential);

      await user.updatePassword(newPasswordController.text);

      ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(content: Text("Password Updated Successfully"))

      );

      Navigator.pop(context);

    } catch(e) {

      ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(content: Text("Error updating password"))

      );

    }

  }

  Widget buildInputField(

      TextEditingController controller,

      String hint,

      IconData icon,

      bool isPassword,

      VoidCallback toggle

      ){

    return Container(

      margin: EdgeInsets.symmetric(vertical: 8),

      padding: EdgeInsets.symmetric(horizontal: 10),

      decoration: BoxDecoration(

        color: Color(0xff7ec8e3),

        borderRadius: BorderRadius.circular(10),

      ),

      child: TextField(

        controller: controller,

        obscureText: isPassword,

        decoration: InputDecoration(

          icon: Icon(icon),

          hintText: hint,

          border: InputBorder.none,

          suffixIcon: IconButton(

            icon: Icon(

                isPassword ? Icons.visibility : Icons.visibility_off

            ),

            onPressed: toggle,

          ),

        ),

      ),

    );

  }

  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(

        backgroundColor: Colors.blue,

        title: Text("Reset Password"),

        leading: IconButton(

          icon: Icon(Icons.arrow_back),

          onPressed: (){

            Navigator.pop(context);

          },

        ),

      ),

      body: Padding(

        padding: EdgeInsets.all(20),

        child: Column(

          children: [

            Container(

              margin: EdgeInsets.symmetric(vertical: 8),

              padding: EdgeInsets.symmetric(horizontal: 10),

              decoration: BoxDecoration(

                color: Color(0xff7ec8e3),

                borderRadius: BorderRadius.circular(10),

              ),

              child: TextField(

                controller: TextEditingController(text: widget.email),

                readOnly: true,

                decoration: InputDecoration(

                  icon: Icon(Icons.email),

                  border: InputBorder.none,

                ),

              ),

            ),

            buildInputField(

                oldPasswordController,

                "Old Password",

                Icons.lock,

                hideOldPassword,

                    (){

                  setState(() {

                    hideOldPassword = !hideOldPassword;

                  });

                }

            ),

            buildInputField(

                newPasswordController,

                "New Password",

                Icons.lock,

                hideNewPassword,

                    (){

                  setState(() {

                    hideNewPassword = !hideNewPassword;

                  });

                }

            ),

            buildInputField(

                confirmPasswordController,

                "Confirm Password",

                Icons.lock,

                hideConfirmPassword,

                    (){

                  setState(() {

                    hideConfirmPassword = !hideConfirmPassword;

                  });

                }

            ),

            SizedBox(height: 20),

            ElevatedButton(

              style: ElevatedButton.styleFrom(

                backgroundColor: Colors.blue,

                minimumSize: Size(double.infinity, 50),

                shape: RoundedRectangleBorder(

                  borderRadius: BorderRadius.circular(25),

                ),

              ),

              onPressed: resetPassword,

              child: Text("Reset Password"),

            ),

            SizedBox(height: 10),

            GestureDetector(

              child: Text(

                "Back to Profile",

                style: TextStyle(

                  decoration: TextDecoration.underline,

                ),

              ),

              onTap: (){

                Navigator.pop(context);

              },

            )

          ],

        ),

      ),

    );

  }

}

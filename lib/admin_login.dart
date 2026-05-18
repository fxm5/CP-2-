import 'package:flutter/material.dart';
import 'admin_home.dart';

class AdminLoginPage extends StatefulWidget {

  @override
  _AdminLoginPageState createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool hidePassword = true;

  void loginAdmin() {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();
    // DEBUG PRINTS

    print("Entered Email: $email");
    print("Entered Password: $password");
    if (email == "adminfatma@admin.com" &&
        password == "admin12345") {
      print("Admin login success");
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Admin Login Successful"))
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AdminHomePage(),
        ),
      );
    } else {
      print("Admin login failed");
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Login Failed"))
      );
    }
  }

  Widget buildField(controller, hint, icon, {bool isPassword = false}) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Color(0xff7ec8e3),
        borderRadius: BorderRadius.circular(10),
      ),

      child: TextField(
        controller: controller,
        obscureText: isPassword ? hidePassword : false,
        decoration: InputDecoration(
          icon: Icon(icon),
          hintText: hint,
          border: InputBorder.none,
          suffixIcon: isPassword
              ? IconButton(
            icon: Icon(
                hidePassword
                    ? Icons.visibility
                    : Icons.visibility_off
            ),
            onPressed: () {
              setState(() {
                hidePassword = !hidePassword;
              });
            },
          )
              : null,
        ),
      ),
    );

  }

  @override

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Admin Login"),
        backgroundColor: Colors.blue,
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
            SizedBox(height: 20),
            buildField(
              emailController,
              "Email",
              Icons.email,
            ),
            buildField(
              passwordController,
              "Password",
              Icons.lock,
              isPassword: true,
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
              onPressed: loginAdmin,
              child: Text("Login"),
            ),

          ],

        ),

      ),

    );

  }

}

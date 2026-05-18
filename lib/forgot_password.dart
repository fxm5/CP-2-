import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';

class ForgotPassword extends StatefulWidget {

  const ForgotPassword({super.key});

  @override

  State<ForgotPassword> createState() => _ForgotPasswordState();

}

class _ForgotPasswordState extends State<ForgotPassword> {

  final emailController = TextEditingController();

  Future<void> sendResetLink() async {

    if (emailController.text.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text("Please enter your email")),

      );

      return;

    }

    try {

      await FirebaseAuth.instance.sendPasswordResetEmail(

        email: emailController.text.trim(),

      );

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text("Reset link sent. Check your email")),

      );

    } on FirebaseAuthException catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(e.message ?? "Error")),

      );

    }

  }

  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(

        title: const Text("Forget Password"),

        backgroundColor: const Color(0xff6DB9C9),

      ),

      body: Padding(

        padding: const EdgeInsets.all(20),

        child: Column(

          children: [

            const SizedBox(height:40),

            const Text(

              "Enter your registered email to receive a reset link",

              textAlign: TextAlign.center,

            ),

            const SizedBox(height:30),

            Container(

              decoration: BoxDecoration(

                color: const Color(0xff8FC8D8),

                borderRadius: BorderRadius.circular(10),

              ),

              child: TextField(

                controller: emailController,

                decoration: const InputDecoration(

                  prefixIcon: Icon(Icons.email),

                  hintText: "Email Address",

                  border: InputBorder.none,

                ),

              ),

            ),

            const SizedBox(height:30),

            ElevatedButton(

              style: ElevatedButton.styleFrom(

                backgroundColor: const Color(0xff6DB9C9),

                minimumSize: const Size(double.infinity, 50),

              ),

              onPressed: sendResetLink,

              child: const Text("Send Reset Link"),

            )

          ],

        ),

      ),

    );

  }

}

import 'package:flutter/material.dart';
import 'SelectionProfilePage.dart';

class OTPPage extends StatefulWidget {
  final String email;
  final String otp;

  const OTPPage({
    super.key,
    required this.email,
    required this.otp,
  });

  @override
  State<OTPPage> createState() => _OTPPageState();
}

class _OTPPageState extends State<OTPPage> {
  final List<TextEditingController> otpControllers =
      List.generate(6, (index) => TextEditingController());

  @override
  void dispose() {
    for (final controller in otpControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget otpBox(TextEditingController controller) {
    return Container(
      width: 40,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        decoration: const InputDecoration(
          counterText: "",
          enabledBorder: UnderlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff6DB9C9),
        title: const Text("OTP Verification"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 60),
            const Text(
              "Enter the OTP sent to",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 5),
            Text(
              widget.email,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                6,
                (index) => otpBox(otpControllers[index]),
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff6DB9C9),
                minimumSize: const Size(200, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text("Verify"),
              onPressed: () {
                final enteredOTP = otpControllers.map((e) => e.text).join();

                if (enteredOTP.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Enter full OTP")),
                  );
                  return;
                }

                if (enteredOTP == widget.otp) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Correct OTP ✅")),
                  );

                  Future.delayed(const Duration(milliseconds: 500), () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SelectionProfilePage(),
                      ),
                    );
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Wrong OTP ❌")),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
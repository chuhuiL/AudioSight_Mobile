import 'package:audiosight/loginScreen.dart';
import 'package:audiosight/widgets/loginButton.dart' show LoginButton;
import 'package:audiosight/widgets/loginTextField.dart';
import 'package:flutter/material.dart';

class ConfirmSignUp extends StatefulWidget {
  const ConfirmSignUp({super.key});

  @override
  State<ConfirmSignUp> createState() => _ConfirmSignUpState();
}

class _ConfirmSignUpState extends State<ConfirmSignUp> {
  final confirmationCodeController = TextEditingController();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Column(
              children: [
                const SizedBox(height: 50),
                const Text(
                  'Confirmation',
                  style: TextStyle(
                      color: Colors.red,
                      fontSize: 32,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(
                  height: 20,
                ),
                Text(
                  'Please enter the confirmation code\nrecieved via email.',
                  style: TextStyle(color: Colors.grey[700], fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(
                  height: 50,
                ),
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 25,
                      ),
                      child: Text(
                        'Confirmation code:',
                        style: TextStyle(color: Colors.grey[700], fontSize: 18),
                      ),
                    )
                  ],
                ),
                LoginTextField(
                  controller: confirmationCodeController,
                  hintText: 'Confirmation Code',
                  useObscure: false,
                  isEnable: true,
                ),
                const SizedBox(
                  height: 50,
                ),
                // LoginButton(
                //     margin: 120,
                //     onTap: () {
                //       // showDialog(
                //       //   context: context,
                //       //   builder: (context) {
                //       //     return const Center(
                //       //       child: CircularProgressIndicator(),
                //       //     );
                //       //   },
                //       // );
                //       Provider.of<AmplifyProvider>(context, listen: false).confirmUser(
                //           confirmationCode:
                //               confirmationCodeController.text.trim());
                //     },
                //     text: 'CONFIRM'),
                Container(
                  decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                          colors: [Color(0xff2B85FF), Color(0xff1A5099)])),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        minimumSize: Size(200, 50),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent),
                    onPressed: () async {
                      // NOTE: Email confirmation is no longer needed with JWT auth
                      // Registration is immediate - redirect to login
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Email confirmation is not required. Please login with your credentials.",
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.blue,
                        ),
                      );
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => LoginPage()),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: Text(
                      "Confirm",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                TextButton(
                    onPressed: () {
                      // Navigator.pop(context);
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => LoginPage()),
                        (Route<dynamic> route) => false, // remove all routes
                      );
                    },
                    child: Text(
                      'Back to Register',
                      style: TextStyle(
                          color: Color(0xff2B85FF),
                          fontWeight: FontWeight.bold,
                          fontSize: 20),
                    ))
              ],
            ),
          ),
        ),
      ),
    );
  }
}

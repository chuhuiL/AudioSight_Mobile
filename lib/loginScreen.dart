import 'package:audiosight/services/auth_service.dart';
import 'package:audiosight/homeScreen.dart';
import 'package:audiosight/widgets/loginTextField.dart';
import 'package:email_validator/email_validator.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool login = true;
  bool create = false;
  bool forget = false;
  final _authService = AuthService();
  bool _isLoading = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final dobController = TextEditingController();

  DateTime? selectedDate;
  int selected = 0;
  List<DropdownMenuEntry> viewList = [
    DropdownMenuEntry(value: 0, label: "Male"),
    DropdownMenuEntry(value: 1, label: "Female"),
    DropdownMenuEntry(value: 1, label: "Other"),
  ];

  bool passwordChecker(String password, String confirm) {
    if (password.length < 8 || confirm.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Password must be at least 8 characters long.'),
        backgroundColor: Colors.red,
      ));
      return false;
    } else if (password != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Passwords do NOT match.'),
        backgroundColor: Colors.red,
      ));
      return false;
    }
    return true;
  }

  bool vaildator() {
    String password = passwordController.text.trim();
    String confirm = confirmPasswordController.text.trim();
    String email = emailController.text.trim();
    if (password.isEmpty || confirm.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter all fields'),
        backgroundColor: Colors.red,
      ));

      return false;
    }
    if (EmailValidator.validate(email) == false) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter a valid email'),
        backgroundColor: Colors.red,
      ));
      return false;
    }
    if (passwordChecker(password, confirm) == false) {
      return false;
    }

    if (firstNameController.text.isEmpty ||
        lastNameController.text.isEmpty ||
        dobController.text.isEmpty) {
      return false;
    }

    return true;
  }

  bool validateEmail() {
    String email = emailController.text.trim();
    if (EmailValidator.validate(email) == false) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter a valid email'),
        backgroundColor: Colors.red,
      ));
      return false;
    }
    return true;
  }

  Future<void> _pickDate() async {
    DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: selectedDate ?? now,
        firstDate: DateTime(1800),
        lastDate: now);
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        final formatter = DateFormat('MM/dd/yyyy');
        dobController.text = formatter.format(picked);
      });
    }
  }

  Future<void> _handleLogin() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email and password'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final result = await _authService.login(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result.success) {
      // Navigate to home screen
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Login failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleRegister() async {
    if (!vaildator()) return;

    setState(() => _isLoading = true);

    final result = await _authService.register(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
      firstName: firstNameController.text,
      lastName: lastNameController.text,
      dateOfBirth: dobController.text.isNotEmpty ? selectedDate?.toIso8601String() : null,
      gender: viewList[selected].label.toUpperCase(),
    );

    setState(() => _isLoading = false);

    if (result.success) {
      // Navigate to home screen
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Registration failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleForgotPassword() async {
    if (!validateEmail()) return;

    setState(() => _isLoading = true);

    final result = await _authService.forgotPassword(emailController.text.trim());

    setState(() => _isLoading = false);

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Password reset email sent'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        forget = false;
        login = true;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Failed to send reset email'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                  height: 200, child: Image.asset('assets/AUD_logos/2.png')),
              SizedBox(
                  height: 150, child: Image.asset('assets/AUD_logos/5.png')),
              if (create) ...[
                Column(
                  children: [],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 25),
                            child: Text(
                              "First Name:",
                              style: TextStyle(
                                  color: Color(0xFF1D59AB), fontSize: 18),
                            ),
                          ),
                          LoginTextField(
                            controller: firstNameController,
                            hintText: "First Name",
                            useObscure: false,
                            isEnable: true,
                          )
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 25),
                            child: Text(
                              "Last Name:",
                              style: TextStyle(
                                  color: Color(0xFF1D59AB), fontSize: 18),
                            ),
                          ),
                          LoginTextField(
                            controller: lastNameController,
                            hintText: "Last Name",
                            useObscure: false,
                            isEnable: true,
                          )
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 10,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 25),
                            child: Text(
                              "Date of Birth:",
                              style: TextStyle(
                                  color: Color(0xFF1D59AB), fontSize: 18),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Expanded(
                                child: LoginTextField(
                                  controller: dobController,
                                  hintText: "mm/dd/yyyy",
                                  useObscure: false,
                                  isEnable: false,
                                  paddingRight: false,
                                ),
                              ),
                              IconButton(
                                  onPressed: () {
                                    _pickDate();
                                  },
                                  icon: Icon(
                                    Icons.calendar_month_outlined,
                                    color: Color(0xFF1D59AB),
                                  ))
                            ],
                          )
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 25),
                            child: Text(
                              "Gender:",
                              style: TextStyle(
                                  color: Color(0xFF1D59AB), fontSize: 18),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                            child: DropdownMenu(
                              inputDecorationTheme: InputDecorationTheme(
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Color(0xFF1D59AB),
                                  ),
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(18)),
                                ),
                              ),
                              width: 170,
                              dropdownMenuEntries: viewList,
                              initialSelection: 0,
                              onSelected: (value) {
                                setState(() {
                                  selected = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              SizedBox(
                height: 10,
              ),
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 25),
                    child: Text(
                      'Username:',
                      style: TextStyle(color: Color(0xFF1D59AB), fontSize: 18),
                    ),
                  ),
                ],
              ),
              LoginTextField(
                controller: emailController,
                prefixIcon: 'assets/images/user.png',
                hintText: 'Email',
                useObscure: false,
                isEnable: true,
              ),
              const SizedBox(
                height: 20,
              ),
              if (!forget) ...[
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 25),
                      child: Text(
                        'Password:',
                        style:
                            TextStyle(color: Color(0xFF1D59AB), fontSize: 18),
                      ),
                    ),
                  ],
                ),
                LoginTextField(
                  controller: passwordController,
                  prefixIcon: 'assets/images/unlock.png',
                  hintText: 'Password',
                  useObscure: true,
                  isEnable: true,
                ),
                if (!create)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                          onPressed: () {
                            setState(() {
                              forget = !forget;
                            });
                          },
                          child: Text(
                            "Forget Password?",
                            style: TextStyle(color: Colors.grey[700]),
                          ))
                    ],
                  ),
                if (create) ...[
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 25),
                        child: Text(
                          'Confirm password:',
                          style:
                              TextStyle(color: Color(0xFF1D59AB), fontSize: 18),
                        ),
                      )
                    ],
                  ),
                  LoginTextField(
                    controller: confirmPasswordController,
                    hintText: 'Re-type Password',
                    useObscure: true,
                    isEnable: true,
                  ),
                ],
                const SizedBox(
                  height: 20,
                ),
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
                      onPressed: _isLoading
                          ? null
                          : () async {
                              if (forget) {
                                await _handleForgotPassword();
                              } else if (!create) {
                                await _handleLogin();
                              } else {
                                await _handleRegister();
                              }
                            },
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              forget
                                  ? "Send Reset Link"
                                  : !create
                                      ? "Log In"
                                      : "Sign Up",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, color: Colors.white),
                            )),
                ),
                SizedBox(
                  height: 20,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      !create
                          ? "Don't have an account?"
                          : "Already have an account?",
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      onPressed: () {
                        setState(() {
                          create = !create;
                        });
                      },
                      child: Text(
                        !create ? "Create an account" : "Log in",
                        style: TextStyle(color: Color(0xff2B85FF)),
                      ),
                    ),
                  ],
                )
              ],
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class LoginTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final String? prefixIcon;
  final String? suffixIcon;
  final bool useObscure;
  final bool isEnable;
  final TextInputType? keyboardType;
  final bool paddingRight;

  const LoginTextField(
      {super.key,
      required this.controller,
      this.hintText = '',
      required this.useObscure,
      required this.isEnable,
      this.paddingRight = true,
      this.keyboardType,
      this.prefixIcon,
      this.suffixIcon});

  @override
  State<LoginTextField> createState() => _LoginTextFieldState();
}

class _LoginTextFieldState extends State<LoginTextField> {
  bool obscureText = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    obscureText = widget.useObscure;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        25,
        0,
        widget.paddingRight ? 25 : 0,
        0,
      ),
      child: TextField(
        enabled: widget.isEnable,
        controller: widget.controller,
        obscureText: obscureText,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(
          prefixIcon: widget.prefixIcon != null
              ? Image.asset(widget.prefixIcon!)
              : null,
          suffixIcon: widget.useObscure
              ? IconButton(
                  onPressed: () {
                    setState(() {
                      obscureText = !obscureText;
                    });
                  },
                  icon: ImageIcon(
                    AssetImage("assets/images/eye-slash.png"),
                    color: Color(0xFF1D59AB),
                  ),
                )
              : null,
          enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF1D59AB)),
              borderRadius: BorderRadius.all(Radius.circular(17))),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF1D59AB)),
          ),
          // fillColor: Colors.grey[100],
          filled: true,
          hintText: widget.hintText,
        ),
      ),
    );
  }
}

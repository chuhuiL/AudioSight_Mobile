import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';

class LoginStateProvider with ChangeNotifier {
  bool logedIn = false;

  LoginStateProvider() {
    getAuthStatus();
  }

  Future<void> getAuthStatus() async {
    final AuthSession res = await Amplify.Auth.fetchAuthSession();
    logedIn = res.isSignedIn;
    notifyListeners();
  }
}

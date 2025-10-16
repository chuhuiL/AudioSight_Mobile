import 'dart:convert';

import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/ModelProvider.dart';

class AmplifyProvider with ChangeNotifier {
  AuthUser? _currentUser;
  String? _confirmUsername;
  String? _step;
  String? _message;
  Map<String?, String?>? _userAttributes;

  AmplifyProvider() {
    fetchAuthSession();
    final subscription =
        Amplify.Hub.listen(HubChannel.Auth, (AuthHubEvent event) {
      fetchAuthSession();
    });
  }

  get currentUser => _currentUser;

  get userAttribute => _userAttributes;

  get step => _step;

  get message => _message;

  Future<void> fetchAuthSession() async {
    try {
      final result = await Amplify.Auth.fetchAuthSession();

      if (result.isSignedIn) {
        _currentUser = await Amplify.Auth.getCurrentUser();
        safePrint('User is signed in: ${result.isSignedIn}');
        fetchCurrentUserAttributes();
      } else {
        _currentUser = null;
      }
      notifyListeners();
    } on AuthException catch (e) {
      safePrint('Error retrieving auth session: ${e.message}');
    }
  }

  Future<void> signInUser(
    String username,
    String password,
  ) async {
    try {
      final result = await Amplify.Auth.signIn(
        username: username,
        password: password,
      );
      await _handleSignInResult(result);
    } on AuthException catch (e) {
      _message = e.message;
      notifyListeners();
      safePrint('Error signing in: ${e.message}');
    }
  }

  Future<void> _handleSignInResult(SignInResult result) async {
    switch (result.nextStep.signInStep) {
      case AuthSignInStep.confirmSignInWithSmsMfaCode:
        final codeDeliveryDetails = result.nextStep.codeDeliveryDetails!;
        _handleCodeDelivery(codeDeliveryDetails);
        break;
      case AuthSignInStep.confirmSignInWithNewPassword:
        safePrint('Enter a new password to continue signing in');
        break;
      case AuthSignInStep.confirmSignInWithCustomChallenge:
        final parameters = result.nextStep.additionalInfo;
        final prompt = parameters['prompt']!;
        safePrint(prompt);
        break;
      case AuthSignInStep.resetPassword:
        // final resetResult = await Amplify.Auth.resetPassword(
        //   username: username,
        // );
        // await _handleResetPasswordResult(resetResult);
        break;
      case AuthSignInStep.confirmSignUp:
        // Resend the sign up code to the registered device.
        // final resendResult = await Amplify.Auth.resendSignUpCode(
        //   username: username,
        // );
        // _handleCodeDelivery(resendResult.codeDeliveryDetails);
        break;
      case AuthSignInStep.done:
        safePrint('Sign in is complete');
        _currentUser = await Amplify.Auth.getCurrentUser();
        notifyListeners();
        break;
      default:
        break;
    }
  }

  void _handleCodeDelivery(AuthCodeDeliveryDetails codeDeliveryDetails) {
    safePrint(
      'A confirmation code has been sent to ${codeDeliveryDetails.destination}. '
      'Please check your ${codeDeliveryDetails.deliveryMedium.name} for the code.',
    );
  }

  // Future<void> autoSignIn() async {
  //   await signInUser(username, password);
  // }

  Future<void> signUpUser({
    required String username,
    required String password,
    required String email,
    required String lastName,
    required String firstName,
    required String sex,
    required String dob,
    String? phoneNumber,
  }) async {
    try {
      final userAttributes = {
        AuthUserAttributeKey.email: email,
        AuthUserAttributeKey.gender: sex,
        AuthUserAttributeKey.givenName: firstName,
        AuthUserAttributeKey.familyName: lastName,
        AuthUserAttributeKey.birthdate: dob
        // additional attributes as needed
      };
      final result = await Amplify.Auth.signUp(
        username: username,
        password: password,
        options: SignUpOptions(
          userAttributes: userAttributes,
        ),
      );
      _confirmUsername = username;
      await _handleSignUpResult(result);
    } on AuthException catch (e) {
      _message = e.message;
      notifyListeners();
      safePrint('Error signing up user: ${e.message}');
    }
  }

  Future<void> confirmUser({
    required String confirmationCode,
  }) async {
    try {
      final result = await Amplify.Auth.confirmSignUp(
        username: _confirmUsername!,
        confirmationCode: confirmationCode,
      );
      // Check if further confirmations are needed or if
      // the sign up is complete.
      await _handleSignUpResult(result);
    } on AuthException catch (e) {
      _message = e.message;
      notifyListeners();
      safePrint('Error confirming user: ${e.message}');
      
      // emit(AmplifyAuthState(
      //     status: Constants.ERROR_MESSAGE_SET, errorMessage: e.message));
    }
  }

  Future<void> _handleSignUpResult(SignUpResult result) async {
    switch (result.nextStep.signUpStep) {
      case AuthSignUpStep.confirmSignUp:
        final codeDeliveryDetails = result.nextStep.codeDeliveryDetails!;
        _handleCodeDelivery(codeDeliveryDetails);
        _step = "confirmSignUp";
        notifyListeners();
        break;
      case AuthSignUpStep.done:
        safePrint('Sign up is complete');
        // emit(AmplifyAuthState(
        //     status: Constants.CONFIRM_SUCCEEDED, errorMessage: ''));

        _step = "AuthSignUpStep.done";
        notifyListeners();
        break;
    }
  }

  Future<void> resetPassword(String username) async {
    try {
      final result = await Amplify.Auth.resetPassword(
        username: username,
      );
      // authCredentials.username = username;
      await _handleResetPasswordResult(result);
    } on AuthException catch (e) {
      safePrint('Error resetting password: ${e.message}');
    }
  }

  Future<void> _handleResetPasswordResult(ResetPasswordResult result) async {
    switch (result.nextStep.updateStep) {
      case AuthResetPasswordStep.confirmResetPasswordWithCode:
        final codeDeliveryDetails = result.nextStep.codeDeliveryDetails!;
        _handleCodeDelivery(codeDeliveryDetails);

        break;
      case AuthResetPasswordStep.done:
        safePrint('Successfully reset password');
        break;
    }
  }

  Future<bool> checkMedQuest() async {
    bool med_q = false;
    final user = await Amplify.DataStore.query(
      User.classType,
      where: User.ID.eq(_currentUser!.userId),
    );
    if (user.isNotEmpty) {
      med_q = user[0].med_quest == null;
    } else {
      med_q = true;
    }

    return med_q;
  }

  Future<void> updateMedQuest(answers) async {
    await Amplify.DataStore.start();
    User updatedUser;
    final user = await Amplify.DataStore.query(
      User.classType,
      where: User.ID.eq(_currentUser!.userId),
    );
    if (user.isNotEmpty) {
      updatedUser = user[0].copyWith(
        med_quest: jsonEncode(answers),
      );
    } else {
      updatedUser = User(
          id: _currentUser!.userId,
          name: " ",
          role: "patient",
          med_quest: jsonEncode(answers));
    }

    await Amplify.DataStore.save(updatedUser);
  }

  // Future<void> confirmResetPassword({
  //   // required String username,
  //   required String newPassword,
  //   required String confirmationCode,
  // }) async {
  //   try {
  //     final result = await Amplify.Auth.confirmResetPassword(
  //       username: authCredentials.username,
  //       newPassword: newPassword,
  //       confirmationCode: confirmationCode,
  //     );
  //     safePrint('Password reset complete: ${result.isPasswordReset}');
  //     emit(AmplifyAuthState(
  //         status: Constants.RESET_SUCCEEDED, errorMessage: ''));
  //   } on AuthException catch (e) {
  //     safePrint('Error resetting password: ${e.message}');
  //     emit(AmplifyAuthState(
  //         status: Constants.ERROR_MESSAGE_SET, errorMessage: e.message));
  //   }
  // }

  // Future<void> updatePassword({
  //   required String oldPassword,
  //   required String newPassword,
  // }) async {
  //   try {
  //     await Amplify.Auth.updatePassword(
  //       oldPassword: oldPassword,
  //       newPassword: newPassword,
  //     );
  //     emit(AmplifyAuthState(
  //         status: Constants.UPDATE_SUCCEEDED, errorMessage: ''));
  //   } on AuthException catch (e) {
  //     safePrint('Error updating password: ${e.message}');
  //     emit(AmplifyAuthState(
  //         status: Constants.ERROR_MESSAGE_SET, errorMessage: e.message));
  //   }
  // }

  Future<void> fetchCurrentUserAttributes() async {
    try {
      final result = await Amplify.Auth.fetchUserAttributes();
      _userAttributes = {
        for (var attr in result) attr.userAttributeKey.key: attr.value,
      };
      notifyListeners();
    } on AuthException catch (e) {
      safePrint('Error fetching user attributes: ${e.message}');
    }
  }

  Future<void> signOutCurrentUser() async {
    final result = await Amplify.Auth.signOut();
    if (result is CognitoCompleteSignOut) {
      safePrint('Sign out completed successfully');
      // emit(AmplifyAuthState(
      //     status: Constants.LOGOUT_SUCCEEDED, errorMessage: ''));
    } else if (result is CognitoFailedSignOut) {
      safePrint('Error signing user out: ${result.exception.message}');
      // emit(AmplifyAuthState(
      //     status: Constants.ERROR_MESSAGE_SET,
      //     errorMessage: result.exception.message));
    }
  }
}

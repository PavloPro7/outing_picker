/// The Google and Apple sign-in sheets of the phone itself. The only file
/// that imports google_sign_in and sign_in_with_apple.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../domain/account.dart';
import '../account/backend_account_service.dart';

/// Google uses the account picker of Android and iOS. Apple is offered on
/// iPhone and iPad only, so it never falls back to a browser.
class NativeIdentityTokens implements IdentityTokenSource {
  NativeIdentityTokens({
    required this._newRawNonce,
    this._googleWebClientId,
    this._googleIosClientId,
    TargetPlatform? platform,
  }) : _platform = platform ?? defaultTargetPlatform;

  final String Function() _newRawNonce;
  final String? _googleWebClientId;
  final String? _googleIosClientId;
  final TargetPlatform _platform;

  Future<void>? _googleInitialized;

  /// google_sign_in takes the nonce once, in initialize(), so one nonce
  /// covers every Google sign-in of this app launch. Google receives its
  /// SHA-256 hash and the backend the raw value.
  late final String _googleRawNonce = _newRawNonce();

  bool get _isAndroid => !kIsWeb && _platform == TargetPlatform.android;
  bool get _isIos => !kIsWeb && _platform == TargetPlatform.iOS;

  /// The Web client ID is needed everywhere, the iOS one on iPhone as well.
  bool get _googleReady =>
      _googleWebClientId != null &&
      (_isAndroid || (_isIos && _googleIosClientId != null));

  @override
  Set<SignInProvider> get providers => {
    if (_googleReady) SignInProvider.google,
    if (_isIos) SignInProvider.apple,
  };

  @override
  Future<IdentityToken> token(SignInProvider provider) => switch (provider) {
    SignInProvider.google => _google(),
    SignInProvider.apple => _apple(),
  };

  Future<IdentityToken> _google() async {
    if (!_googleReady) {
      throw const AccountException(
        'Google sign-in is not set up in this build.',
      );
    }
    try {
      final initialized = _googleInitialized ??= GoogleSignIn.instance
          .initialize(
            clientId: _isIos ? _googleIosClientId : null,
            serverClientId: _googleWebClientId,
            nonce: _hash(_googleRawNonce),
          );
      try {
        await initialized;
      } on Object {
        // A failed start must not block every later attempt.
        _googleInitialized = null;
        rethrow;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AccountException('Google returned no identity token.');
      }
      return IdentityToken(idToken, nonce: _googleRawNonce);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelled();
      }
      throw AccountException('Google sign-in failed: ${error.code.name}');
    } on AccountException {
      rethrow;
    } on Exception catch (error) {
      throw AccountException('Google sign-in failed: $error');
    }
  }

  Future<IdentityToken> _apple() async {
    if (!_isIos) {
      throw const AccountException(
        'Apple sign-in works on iPhone and iPad only.',
      );
    }
    final rawNonce = _newRawNonce();
    try {
      // The email is all the app shows. The name is not asked for.
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email],
        nonce: _hash(rawNonce),
      );
      final idToken = credential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AccountException('Apple returned no identity token.');
      }
      return IdentityToken(idToken, nonce: rawNonce);
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw const SignInCancelled();
      }
      throw AccountException('Apple sign-in failed: ${error.code.name}');
    } on AccountException {
      rethrow;
    } on Exception catch (error) {
      throw AccountException('Apple sign-in failed: $error');
    }
  }

  static String _hash(String value) =>
      sha256.convert(utf8.encode(value)).toString();
}

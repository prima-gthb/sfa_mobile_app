import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PkcePair {
  const PkcePair({
    required this.verifier,
    required this.challenge,
    required this.state,
  });

  final String verifier;
  final String challenge;
  final String state;

  String get method => 'S256';
}

String base64UrlNoPadding(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

String challengeForVerifier(String verifier) =>
    base64UrlNoPadding(sha256.convert(utf8.encode(verifier)).bytes);

PkcePair generatePkce({Random? random, String? verifier, String? state}) {
  final rng = random ?? Random.secure();
  final verifierValue = verifier ??
      base64UrlNoPadding(List<int>.generate(32, (_) => rng.nextInt(256)));
  final stateValue = state ??
      base64UrlNoPadding(List<int>.generate(16, (_) => rng.nextInt(256)));
  return PkcePair(
    verifier: verifierValue,
    challenge: challengeForVerifier(verifierValue),
    state: stateValue,
  );
}

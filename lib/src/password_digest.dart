import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/dart.dart';

const _scheme = 'pbkdf2-sha256-v1';
const _saltLength = 16;
const _hashLength = 32;
const _iterations = 600000;

Future<String> hashAccountPassword(String password) async {
  final random = Random.secure();
  final salt = List.generate(_saltLength, (_) => random.nextInt(256));
  final hash = await _deriveKey(password, salt);
  return '$_scheme:${base64Encode(salt)}:${base64Encode(hash)}';
}

Future<bool> verifyAccountPassword(String password, String digest) async {
  final parts = digest.split(':');
  if (parts.length != 3 || parts.first != _scheme) return false;

  final List<int> salt;
  final List<int> expected;
  try {
    salt = base64Decode(parts[1]);
    expected = base64Decode(parts[2]);
  } on FormatException {
    return false;
  }
  if (salt.length != _saltLength || expected.length != _hashLength) {
    return false;
  }
  final actual = await _deriveKey(password, salt);
  var difference = 0;
  for (var index = 0; index < _hashLength; index++) {
    difference |= actual[index] ^ expected[index];
  }
  return difference == 0;
}

Future<List<int>> _deriveKey(String password, List<int> salt) {
  return Isolate.run(() async {
    final algorithm = DartPbkdf2(
      macAlgorithm: DartHmac.sha256(),
      iterations: _iterations,
      bits: _hashLength * 8,
      pausePeriod: Duration.zero,
    );
    final key = await algorithm.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return key.extractBytes();
  });
}

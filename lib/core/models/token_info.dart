import '../constants.dart';

class TokenInfo {
  final String token;
  final int exp;
  final int expiresInSec;

  const TokenInfo({
    required this.token,
    required this.exp,
    required this.expiresInSec,
  });

  static TokenInfo fromJson(Map<String, dynamic> j) => TokenInfo(
        token: str(j["token"]),
        exp: toIntLoose(j["exp"]),
        expiresInSec: toIntLoose(j["expiresInSec"]),
      );
}

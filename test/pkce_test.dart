import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/pkce.dart';

void main() {
  test('challengeForVerifier cocok dengan vektor uji RFC 7636', () {
    const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
    expect(
      challengeForVerifier(verifier),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });

  test('generatePkce menghasilkan verifier dan state yang aman', () {
    final pkce = generatePkce();
    expect(pkce.verifier.length, greaterThanOrEqualTo(43));
    expect(pkce.verifier, matches(RegExp(r'^[A-Za-z0-9\-._~]+$')));
    expect(pkce.challenge, challengeForVerifier(pkce.verifier));
    expect(pkce.challenge, isNot(contains('=')));
    expect(pkce.state, isNotEmpty);
    expect(pkce.method, 'S256');

    final other = generatePkce();
    expect(other.verifier, isNot(pkce.verifier));
    expect(other.state, isNot(pkce.state));
  });
}

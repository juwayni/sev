/// A verified Google identity obtained from native sign-in, before it's
/// been exchanged with the backend. Carries the raw ID token so the
/// backend can verify it cryptographically — email/name here are only for
/// UI prefill convenience (e.g. showing the name while registering), never
/// trusted as identity proof by themselves.
class GoogleAuthProfile {
  final String idToken;
  final String email;
  final String name;

  const GoogleAuthProfile({
    required this.idToken,
    required this.email,
    required this.name,
  });
}

enum GoogleLoginResult {
  success,
  needsRegister,
  failed,
}

class GoogleLoginOutcome {
  final GoogleLoginResult result;
  final GoogleAuthProfile? profile;

  const GoogleLoginOutcome(this.result, {this.profile});
}

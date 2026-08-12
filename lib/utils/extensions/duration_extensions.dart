extension DurationToString on Duration {
  String durationToString() {
    final int minutes = inMinutes;
    final int seconds = inSeconds % 60;

    final String minutesStr = minutes.toString().padLeft(2, '0');
    final String secondsStr = seconds.toString().padLeft(2, '0');

    return '$minutesStr:$secondsStr';
  }
}

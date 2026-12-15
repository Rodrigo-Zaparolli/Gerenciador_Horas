class UsagePulse {
  const UsagePulse(this.revision, this.ownsLease);
  final int revision;
  final bool ownsLease;
}

abstract class UsageSink {
  Future<String> open();
  Future<UsagePulse> pulse(String session, int revision, int activeSeconds,
      {required bool release, required bool close});
}

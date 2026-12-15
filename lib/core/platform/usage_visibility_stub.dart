/// Desktop focus/minimization is supplied by Flutter's application lifecycle.
class UsageVisibility {
  UsageVisibility(void Function(bool) onChanged);
  bool get visible => true;
  void dispose() {}
}

class SyncTrigger {
  static void Function()? onLocalChange;

  static void notifyLocalChange() {
    onLocalChange?.call();
  }
}

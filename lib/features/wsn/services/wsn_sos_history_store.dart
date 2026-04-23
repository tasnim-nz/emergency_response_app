import '../models/wsn_emergency_history_entry.dart';

/// In-memory list of past SOS runs (resets when app process dies — fine for coursework demo).
class WsnSosHistoryStore {
  WsnSosHistoryStore._();
  static final WsnSosHistoryStore instance = WsnSosHistoryStore._();

  final List<WsnEmergencyHistoryEntry> _entries = [];

  /// Newest first.
  List<WsnEmergencyHistoryEntry> get entriesNewestFirst =>
      List<WsnEmergencyHistoryEntry>.unmodifiable(_entries.reversed);

  void add(WsnEmergencyHistoryEntry e) {
    _entries.add(e);
  }

  int get count => _entries.length;

  void clear() {
    _entries.clear();
  }
}

/// In the order they are listed.
enum ServiceStatus {
  failed('Failed'),
  changing('Changing'),
  running('Running'),

  /// Did its work and ended, as intended.
  finished('Finished'),
  stopped('Stopped');

  const ServiceStatus(this.label);

  final String label;
}

enum ServiceAction { start, stop, restart }

/// A program that the server runs in the background.
typedef ServerService = ({
  /// Without ".service".
  String name,
  String description,
  ServiceStatus status,

  /// How long it has been running. Null if it is not, or if unknown.
  Duration? runningFor,

  /// Null if the server doesn't start it by itself or this can't be chosen.
  bool? startsWithServer,

  /// Whether the server could become unreachable if it were changed.
  bool isProtected,
});

/// [time] and [source] are null in logs that a program writes itself, where
/// they are part of [text].
typedef LogLine = ({
  DateTime? time,
  String? source,
  String text,
  LogLevel level,
});

enum LogLevel { normal, warning, error }

/// How far back a downloaded log goes.
enum LogPeriod {
  day('Last 24 hours', '-24h'),
  week('Last 7 days', '-7d'),
  all('Everything', null);

  const LogPeriod(this.label, this.since);

  final String label;

  /// As journalctl expects it.
  final String? since;
}

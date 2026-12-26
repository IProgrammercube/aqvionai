/// What a server is doing at one moment. Rates are null in the first reading,
/// as they are the difference between two readings.
class ServerActivity {
  const ServerActivity({
    required this.time,
    required this.system,
    required this.uptime,
    required this.load,
    required this.users,
    required this.cpu,
    required this.cores,
    required this.memory,
    required this.disks,
    required this.network,
    required this.diskSpeed,
    required this.processes,
  });

  final DateTime time;

  /// Such as "Ubuntu 24.04.1 LTS".
  final String system;
  final Duration uptime;

  /// Average number of running or waiting processes over 1, 5 and 15 minutes.
  final List<double> load;

  /// How many terminals are logged in.
  final int users;

  /// Share of all cores in use, 0 to 100.
  final double? cpu;

  /// The same for each core.
  final List<double> cores;
  final MemoryUse memory;
  final List<DiskUse> disks;

  /// Received and sent.
  final Speeds? network;

  /// Read and written.
  final Speeds? diskSpeed;
  final List<ServerProcess> processes;
}

/// Bytes per second.
typedef Speeds = ({double incoming, double outgoing});

/// In bytes.
typedef MemoryUse = ({int used, int total, int swapUsed, int swapTotal});

/// In bytes. [folder] is where the disk is found.
typedef DiskUse = ({String folder, int used, int available, int total});

double percent(num part, num whole) =>
    whole <= 0 ? 0 : (part / whole * 100).clamp(0, 100).toDouble();

class ServerProcess {
  const ServerProcess({
    required this.id,
    required this.started,
    required this.name,
    required this.command,
    required this.user,
    required this.cpu,
    required this.memory,
    required this.canStop,
  });

  final int id;

  /// Tells it apart from a later process with the same [id].
  final int started;
  final String name;

  /// With its options.
  final String command;
  final String user;

  /// Share of all cores in use, 0 to 100.
  final double? cpu;

  /// In bytes.
  final int memory;

  /// Whether the signed-in user may stop it without harming the server.
  final bool canStop;
}

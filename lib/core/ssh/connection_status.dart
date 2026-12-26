enum ConnectionStatus { disconnected, connecting, connected }

/// Why the last connection failed or ended.
typedef ConnectionNotice = ({String text, bool isError});

class CallStatus {
  const CallStatus({required this.isAvailable, required this.message});

  final bool isAvailable;
  final String message;
}

abstract interface class CallStatusRepository {
  CallStatus getStatus();
}

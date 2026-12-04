import '../domain/call_status_repository.dart';

class UnavailableCallStatusRepository implements CallStatusRepository {
  @override
  CallStatus getStatus() => const CallStatus(
    isAvailable: false,
    message:
        'Call control is not connected. Answering cellular calls requires an eligible Android default-dialer implementation; ordinary Flutter apps cannot answer them freely.',
  );
}

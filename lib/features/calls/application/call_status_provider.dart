import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/unavailable_call_status_repository.dart';
import '../domain/call_status_repository.dart';

final callStatusRepositoryProvider = Provider<CallStatusRepository>(
  (ref) => UnavailableCallStatusRepository(),
);

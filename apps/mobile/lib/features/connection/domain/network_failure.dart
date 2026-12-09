import 'dart:async';

import 'package:alpaso/features/auth/domain/auth_failure.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/data/reception_repository.dart';
import 'package:alpaso/features/business/domain/business_failure.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Si el error es por falta de conexión con el servidor, y no una regla del
/// servidor ni un fallo de la app (parte 9E).
bool isNetworkFailure(Object? error) => switch (error) {
  BookingFailure(:final reason) => reason == BookingFailureReason.network,
  ExploreFailure(:final reason) => reason == ExploreFailureReason.network,
  BusinessFailure(:final reason) => reason == BusinessFailureReason.network,
  ReceptionFailure(:final reason) => reason == ReceptionFailureReason.network,
  AuthFailure(:final reason) => reason == AuthFailureReason.network,
  // Las pantallas que leen el servidor sin traducir sus errores (ingresos,
  // avisos): lo que no es una respuesta del servidor es la red.
  sb.PostgrestException() ||
  sb.StorageException() ||
  FormatException() => false,
  sb.AuthException() => error is sb.AuthRetryableFetchException,
  TimeoutException() || Exception() => true,
  _ => false,
};

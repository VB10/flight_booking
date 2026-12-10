import 'dart:async';

import 'package:cache_manager/cache_manager.dart';
import 'package:flight_booking/product/network/network_manager.dart';
import 'package:flight_booking/product/service/auth_service.dart';
import 'package:flight_booking/product/service/flight_service.dart';
import 'package:gen/gen.dart';
import 'package:vexana/vexana.dart';

/// Records every login and answers with [result].
final class FakeAuthService implements IAuthService {
  final List<LoginRequestModel> requests = [];
  late NetworkResult<LoginResponseModel, ProductErrorModel> result;

  /// Set it to hold the request open (loading state).
  Completer<void>? gate;

  @override
  Future<NetworkResult<LoginResponseModel, ProductErrorModel>> login(
    LoginRequestModel request,
  ) async {
    requests.add(request);
    await gate?.future;
    return result;
  }

  @override
  Future<NetworkResult<ProfileResponseModel, ProductErrorModel>> getProfile() =>
      throw UnimplementedError();
}

/// Answers checkouts from [results], in order, and records the keys.
final class FakeFlightService implements IFlightService {
  final List<NetworkResult<CheckoutResponseModel, ProductErrorModel>> results =
      [];
  final List<String> keys = [];

  @override
  Future<NetworkResult<CheckoutResponseModel, ProductErrorModel>> checkout(
    CheckoutRequestModel request, {
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    return results.removeAt(0);
  }

  @override
  Future<NetworkResult<FlightsResponseModel, ProductErrorModel>> getFlights() =>
      throw UnimplementedError();
}

/// Only what `AuthCubit.setSession` touches; anything else throws.
final class FakeCacheManager implements ICacheManager {
  final List<CacheModel> writtenModels = [];

  @override
  Future<void> writeModel<T extends CacheModel>(CacheKey key, T value) async =>
      writtenModels.add(value);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeFallbackStore implements IFallbackStore {
  final Map<String, String> _values = {};

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  String? read(String key) => _values[key];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeNetworkManager implements IProductNetworkManager {
  String? token;

  @override
  void setAuthToken(String token) => this.token = token;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

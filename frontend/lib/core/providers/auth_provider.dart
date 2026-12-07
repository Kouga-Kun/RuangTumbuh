import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/network/api_client.dart';
import '../models/user_model.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final selectedChildIdProvider = StateProvider<int?>((ref) => null);
final childModeLockedProvider = StateProvider<bool>((ref) => false);

const String kSelectedChildPrefsKey = 'majorfit_selected_child_id';
const String kChildModeLockedPrefsKey = 'majorfit_child_mode_locked';

Future<void> enterChildModeSession(WidgetRef ref, int childId) async {
  ref.read(selectedChildIdProvider.notifier).state = childId;
  ref.read(childModeLockedProvider.notifier).state = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kSelectedChildPrefsKey, childId);
    await prefs.setBool(kChildModeLockedPrefsKey, true);
  } catch (_) {}
}

Future<void> exitChildModeSession(WidgetRef ref) async {
  ref.read(childModeLockedProvider.notifier).state = false;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kChildModeLockedPrefsKey, false);
  } catch (_) {}
}

Future<void> clearChildModeSessionStorage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kSelectedChildPrefsKey);
    await prefs.remove(kChildModeLockedPrefsKey);
  } catch (_) {}
}

class AuthState {
  final bool isInitialized;
  final bool isLoading;
  final UserModel? user;
  final String? token;
  final String? errorMessage;

  const AuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.user,
    this.token,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null && token != null && token!.isNotEmpty;
  bool get isAdmin => user?.isAdmin ?? false;
  bool get isParent => user?.isParent ?? false;

  String get homeRoute {
    if (isAdmin) return '/admin/dashboard';
    return '/parent/dashboard';
  }

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    UserModel? user,
    bool clearUser = false,
    String? token,
    bool clearToken = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      token: clearToken ? null : (token ?? this.token),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  static const _tokenKey = 'majorfit_auth_token';
  final ApiClient _api;
  final void Function(int? childId, bool locked)? onChildSessionSynced;

  AuthNotifier(this._api, {this.onChildSessionSynced}) : super(const AuthState()) {
    _api.onUnauthorized = () {
      _clearSessionLocal();
    };
    bootstrap();
  }

  Future<void> bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken == null || savedToken.isEmpty) {
        onChildSessionSynced?.call(null, false);
        state = state.copyWith(isInitialized: true, clearUser: true, clearToken: true);
        return;
      }

      _api.setToken(savedToken);
      final res = await _api.get('/auth/me');
      final userJson = (res['data'] as Map<String, dynamic>)['user'] as Map<String, dynamic>;
      final user = UserModel.fromJson(userJson);

      final savedLocked = prefs.getBool(kChildModeLockedPrefsKey) ?? false;
      final savedChildId = prefs.getInt(kSelectedChildPrefsKey);
      final ownsSavedChild = user.isParent && savedChildId != null && user.children.any((c) => c.id == savedChildId);
      if (ownsSavedChild) {
        onChildSessionSynced?.call(savedChildId, savedLocked);
      } else {
        await clearChildModeSessionStorage();
        onChildSessionSynced?.call(null, false);
      }

      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: user,
        token: savedToken,
      );
    } catch (_) {
      await _clearSessionLocal();
    }
  }

  Future<UserModel> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });

      final data = res['data'] as Map<String, dynamic>;
      final token = data['token'].toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await clearChildModeSessionStorage();
      onChildSessionSynced?.call(null, false);

      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: user,
        token: token,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<UserModel> registerParent({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String relationshipType,
    String? phone,
    String? city,
    String? parentPin,
    required bool consentAccepted,
    Map<String, dynamic>? firstChild,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _api.post('/auth/register-parent', data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'relationship_type': relationshipType,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (parentPin != null && parentPin.trim().isNotEmpty) 'parent_pin': parentPin.trim(),
        'consent_accepted': consentAccepted,
        'first_child': ?firstChild,
      });

      final data = res['data'] as Map<String, dynamic>;
      final token = data['token'].toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await clearChildModeSessionStorage();
      onChildSessionSynced?.call(null, false);

      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: user,
        token: token,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    if (!state.isAuthenticated) return;
    try {
      final res = await _api.get('/auth/me');
      final userJson = (res['data'] as Map<String, dynamic>)['user'] as Map<String, dynamic>;
      state = state.copyWith(user: UserModel.fromJson(userJson));
    } catch (_) {
      // Keep current session unless 401 triggers interceptor
    }
  }

  Future<void> logout() async {
    try {
      if (state.token != null) {
        await _api.post('/auth/logout');
      }
    } catch (_) {
      // Always clear local session even if server call fails
    } finally {
      await _clearSessionLocal();
    }
  }

  Future<void> _clearSessionLocal() async {
    _api.setToken(null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
    await clearChildModeSessionStorage();
    onChildSessionSynced?.call(null, false);
    state = const AuthState(isInitialized: true, isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(apiClientProvider),
    onChildSessionSynced: (childId, locked) {
      ref.read(selectedChildIdProvider.notifier).state = childId;
      ref.read(childModeLockedProvider.notifier).state = locked;
    },
  );
});

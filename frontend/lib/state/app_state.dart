import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../models/models.dart';

/// Estado global: sesión, favoritos y contador de avisos sin leer.
/// También expone los métodos de la API ya tipados.
class AppState extends ChangeNotifier {
  AppState({Api? api}) : api = api ?? Api() {
    this.api.onUnauthorized = () => _clearSession(notify: true);
  }

  final Api api;
  AppUser? user;
  bool ready = false;
  int unread = 0;
  final Set<int> favoriteIds = {};

  bool get loggedIn => user != null;

  // ── Sesión ──────────────────────────────────────────────
  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) {
      api.token = token;
      try {
        final res = await api.get('/auth/me');
        user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
        await refreshBadges();
      } on ApiException catch (e) {
        if (!e.isNetwork) await _clearSession();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _saveSession(Map<String, dynamic> res) async {
    api.token = res['token'] as String;
    user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', api.token!);
    await refreshBadges();
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    await _saveSession(await api.post('/auth/login', {'email': email, 'password': password}));
  }

  Future<void> register(String name, String email, String password, List<int> genreIds) async {
    await _saveSession(
      await api.post('/auth/register', {'fullName': name, 'email': email, 'password': password, 'genreIds': genreIds}),
    );
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout');
    } catch (_) {}
    await _clearSession(notify: true);
  }

  Future<void> _clearSession({bool notify = false}) async {
    api.token = null;
    user = null;
    unread = 0;
    favoriteIds.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (notify) notifyListeners();
  }

  Future<void> refreshBadges() async {
    if (api.token == null) return;
    try {
      final n = await api.get('/notifications/me', {'unread': 'true'});
      unread = (n['meta']['unread'] ?? 0) as int;
      final f = await api.get('/favorites');
      favoriteIds
        ..clear()
        ..addAll((f['data'] as List).map((m) => (m as Map)['id'] as int));
      notifyListeners();
    } catch (_) {}
  }

  void setUnread(int value) {
    unread = value;
    notifyListeners();
  }

  // ── Catálogo ────────────────────────────────────────────
  Future<List<Genre>> genres() async =>
      ((await api.get('/genres'))['data'] as List).map((g) => Genre.fromJson(g as Map<String, dynamic>)).toList();

  Future<Paged<Movie>> nowShowing({String? genre}) async =>
      Paged.movies(await api.get('/movies/now-showing', {'genre': genre, 'perPage': 50}));

  Future<Paged<Movie>> upcoming() async => Paged.movies(await api.get('/movies/upcoming', {'perPage': 50}));

  Future<Paged<Movie>> search({String? q, String? genre, int? year, String? sort}) async {
    final query = {'genre': genre, 'year': year, 'sort': sort, 'perPage': 50};
    if (q != null && q.trim().isNotEmpty) {
      return Paged.movies(await api.get('/movies/search', {...query, 'q': q.trim()}));
    }
    return Paged.movies(await api.get('/movies', query));
  }

  Future<Movie> movie(int id) async => Movie.fromJson((await api.get('/movies/$id'))['data'] as Map<String, dynamic>);

  Future<List<Review>> reviews(int movieId) async => ((await api.get('/movies/$movieId/reviews'))['data'] as List)
      .map((r) => Review.fromJson(r as Map<String, dynamic>))
      .toList();

  Future<List<EventItem>> events({String? type}) async => ((await api.get('/events', {'type': type}))['data'] as List)
      .map((e) => EventItem.fromJson(e as Map<String, dynamic>))
      .toList();

  Future<List<Cinema>> cinemas() async =>
      ((await api.get('/cinemas'))['data'] as List).map((c) => Cinema.fromJson(c as Map<String, dynamic>)).toList();

  Future<List<Showtime>> showtimes({int? movieId, String? date, int? cinemaId}) async =>
      ((await api.get('/showtimes', {'movieId': movieId, 'date': date, 'cinemaId': cinemaId}))['data'] as List)
          .map((s) => Showtime.fromJson(s as Map<String, dynamic>))
          .toList();

  Future<SeatMap> seatMap(int showtimeId) async =>
      SeatMap.fromJson((await api.get('/showtimes/$showtimeId/seats'))['data'] as Map<String, dynamic>);

  // ── Usuario ─────────────────────────────────────────────
  Future<List<Movie>> favorites() async {
    final list = ((await api.get('/favorites'))['data'] as List)
        .map((m) => Movie.fromJson(m as Map<String, dynamic>))
        .toList();
    favoriteIds
      ..clear()
      ..addAll(list.map((m) => m.id));
    notifyListeners();
    return list;
  }

  Future<void> toggleFavorite(int movieId) async {
    final was = favoriteIds.contains(movieId);
    was ? favoriteIds.remove(movieId) : favoriteIds.add(movieId);
    notifyListeners();
    try {
      if (was) {
        await api.delete('/favorites/$movieId');
      } else {
        await api.post('/favorites', {'movieId': movieId});
      }
    } catch (e) {
      was ? favoriteIds.add(movieId) : favoriteIds.remove(movieId);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> saveReview({int? reviewId, required int movieId, required int rating, required String comment}) async {
    if (reviewId == null) {
      await api.post('/reviews', {'movieId': movieId, 'rating': rating, 'comment': comment});
    } else {
      await api.put('/reviews/$reviewId', {'rating': rating, 'comment': comment});
    }
  }

  Future<void> deleteReview(int id) async => api.delete('/reviews/$id');

  Future<Reservation> reserve(int showtimeId, List<int> seatIds) async {
    final res = await api.post('/reservations', {'showtimeId': showtimeId, 'seatIds': seatIds});
    await refreshBadges();
    return Reservation.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<Reservation>> myReservations() async => ((await api.get('/reservations/me'))['data'] as List)
      .map((r) => Reservation.fromJson(r as Map<String, dynamic>))
      .toList();

  Future<Reservation> cancelReservation(int id) async =>
      Reservation.fromJson((await api.post('/reservations/$id/cancel'))['data'] as Map<String, dynamic>);

  Future<TicketPass> ticket(int reservationId) async =>
      TicketPass.fromJson((await api.get('/reservations/$reservationId/ticket'))['data'] as Map<String, dynamic>);

  Future<List<NotificationItem>> notifications() async {
    final res = await api.get('/notifications/me');
    setUnread((res['meta']['unread'] ?? 0) as int);
    return (res['data'] as List).map((n) => NotificationItem.fromJson(n as Map<String, dynamic>)).toList();
  }

  Future<void> markRead(int id) async {
    await api.patch('/notifications/$id/read');
    if (unread > 0) setUnread(unread - 1);
  }

  Future<void> markAllRead() async {
    await api.patch('/notifications/read-all');
    setUnread(0);
  }

  Future<Map<String, dynamic>> profile() async => (await api.get('/users/me')) as Map<String, dynamic>;

  Future<Map<String, dynamic>> updateProfile(Map<String, Object?> data) async {
    final res = (await api.put('/users/me', data)) as Map<String, dynamic>;
    user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    notifyListeners();
    return res;
  }
}

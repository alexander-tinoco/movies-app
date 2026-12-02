// Modelos que reflejan las respuestas JSON de la API (camelCase).

num _n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
DateTime _d(dynamic v) => DateTime.parse('$v');
DateTime? _dn(dynamic v) => v == null ? null : DateTime.parse('$v');

class Genre {
  Genre(this.id, this.name, this.slug);
  final int id;
  final String name;
  final String slug;
  factory Genre.fromJson(Map<String, dynamic> j) => Genre(j['id'] as int, j['name'] as String, j['slug'] as String);
}

class Movie {
  Movie.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        title = j['title'] as String,
        synopsis = (j['synopsis'] ?? '') as String,
        classification = (j['classification'] ?? '') as String,
        durationMinutes = (j['durationMinutes'] ?? 0) as int,
        releaseDate = j['releaseDate'] == null ? null : DateTime.parse(j['releaseDate'] as String),
        posterUrl = j['posterUrl'] as String?,
        backdropUrl = j['backdropUrl'] as String?,
        originalTitle = j['originalTitle'] as String?,
        tagline = j['tagline'] as String?,
        director = j['director'] as String?,
        cast = ((j['cast'] ?? []) as List).map((c) => CastMember.fromJson(c as Map<String, dynamic>)).toList(),
        tmdbVote = _n(j['tmdbVote']).toDouble(),
        tmdbId = j['tmdbId'] as int?,
        trailerUrl = j['trailerUrl'] as String?,
        artPalette = j['artPalette'] as String?,
        ratingAvg = _n(j['ratingAvg']).toDouble(),
        ratingsCount = (j['ratingsCount'] ?? 0) as int,
        status = (j['status'] ?? 'now_showing') as String,
        genres = ((j['genres'] ?? []) as List).map((g) => Genre.fromJson(g as Map<String, dynamic>)).toList(),
        daysUntilRelease = j['daysUntilRelease'] as int?,
        isFavorite = j['isFavorite'] as bool?,
        myReview = j['myReview'] == null ? null : Review.fromJson(j['myReview'] as Map<String, dynamic>);

  final int id;
  final String title;
  final String synopsis;
  final String classification;
  final int durationMinutes;
  final DateTime? releaseDate;
  final String? posterUrl;
  final String? backdropUrl;
  final String? originalTitle;
  final String? tagline;
  final String? director;
  final List<CastMember> cast;
  final double tmdbVote;
  final int? tmdbId;
  final String? trailerUrl;
  final String? artPalette;
  final double ratingAvg;
  final int ratingsCount;
  final String status;
  final List<Genre> genres;
  final int? daysUntilRelease;
  final bool? isFavorite;
  final Review? myReview;

  bool get isUpcoming => status == 'upcoming';
  String get genreLine => genres.map((g) => g.name).join(', ');
}

class CastMember {
  CastMember.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        character = j['character'] as String?,
        profileUrl = j['profileUrl'] as String?;
  final String name;
  final String? character;
  final String? profileUrl;
}

class Review {
  Review.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        userId = j['userId'] as int,
        movieId = j['movieId'] as int,
        rating = j['rating'] as int,
        comment = j['comment'] as String,
        author = (j['user'] as Map?)?['fullName'] as String?,
        createdAt = _d(j['createdAt']);
  final int id;
  final int userId;
  final int movieId;
  final int rating;
  final String comment;
  final String? author;
  final DateTime createdAt;
}

class Room {
  Room.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        cinemaId = j['cinemaId'] as int,
        name = j['name'] as String,
        format = j['format'] as String,
        rowsCount = j['rowsCount'] as int,
        seatsPerRow = j['seatsPerRow'] as int,
        cinema = j['cinema'] == null ? null : Cinema.fromJson(j['cinema'] as Map<String, dynamic>);
  final int id;
  final int cinemaId;
  final String name;
  final String format;
  final int rowsCount;
  final int seatsPerRow;
  final Cinema? cinema;
  int get capacity => rowsCount * seatsPerRow;
}

class Cinema {
  Cinema.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['name'] as String,
        address = j['address'] as String,
        city = j['city'] as String,
        latitude = _n(j['latitude']).toDouble(),
        longitude = _n(j['longitude']).toDouble(),
        rooms = ((j['rooms'] ?? []) as List).map((r) => Room.fromJson(r as Map<String, dynamic>)).toList();
  final int id;
  final String name;
  final String address;
  final String city;
  final double latitude;
  final double longitude;
  final List<Room> rooms;
}

class Showtime {
  Showtime.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        movieId = j['movieId'] as int,
        roomId = j['roomId'] as int,
        startsAt = _d(j['startsAt']),
        language = j['language'] as String,
        price = _n(j['price']),
        availableSeats = j['availableSeats'] as int?,
        capacity = j['capacity'] as int?,
        movie = j['movie'] == null ? null : Movie.fromJson(j['movie'] as Map<String, dynamic>),
        room = j['room'] == null ? null : Room.fromJson(j['room'] as Map<String, dynamic>);
  final int id;
  final int movieId;
  final int roomId;
  final DateTime startsAt;
  final String language;
  final num price;
  final int? availableSeats;
  final int? capacity;
  final Movie? movie;
  final Room? room;
  String get languageLabel => language == 'sub' ? 'Subtitulada' : 'Doblada';
}

class SeatInfo {
  SeatInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        row = j['row'] as String,
        number = j['number'] as int,
        label = j['label'] as String,
        type = j['type'] as String,
        taken = j['status'] == 'taken';
  final int id;
  final String row;
  final int number;
  final String label;
  final String type;
  final bool taken;
  bool get accessible => type == 'accessible';
}

class SeatMap {
  SeatMap.fromJson(Map<String, dynamic> j)
      : price = _n(j['price']),
        rows = j['rows'] as int,
        seatsPerRow = j['seatsPerRow'] as int,
        seats = (j['seats'] as List).map((s) => SeatInfo.fromJson(s as Map<String, dynamic>)).toList();
  final num price;
  final int rows;
  final int seatsPerRow;
  final List<SeatInfo> seats;
}

class Reservation {
  Reservation.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        code = j['code'] as String,
        status = j['status'] as String,
        seatsCount = j['seatsCount'] as int,
        total = _n(j['total']),
        createdAt = _d(j['createdAt']),
        showtime = Showtime.fromJson(j['showtime'] as Map<String, dynamic>),
        seatLabels = ((j['seats'] ?? []) as List)
            .map((s) => (s as Map)['seat'])
            .whereType<Map>()
            .map((s) => '${s['rowLabel']}${s['number']}')
            .toList(),
        ticketStatus = (j['ticket'] as Map?)?['status'] as String?;
  final int id;
  final String code;
  final String status;
  final int seatsCount;
  final num total;
  final DateTime createdAt;
  final Showtime showtime;
  final List<String> seatLabels;
  final String? ticketStatus;
  bool get cancelled => status == 'cancelled';
  bool get past => showtime.startsAt.isBefore(DateTime.now());
}

class TicketPass {
  TicketPass.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        status = j['status'] as String,
        usedAt = _dn(j['usedAt']),
        qrPayload = j['qrPayload'] as String,
        code = j['code'] as String,
        movie = Movie.fromJson(j['movie'] as Map<String, dynamic>),
        startsAt = _d(j['startsAt']),
        language = j['language'] as String,
        cinema = j['cinema'] as String,
        room = j['room'] as String,
        format = j['format'] as String,
        seats = (j['seats'] as List).cast<String>(),
        total = _n(j['total']);
  final int id;
  final String status;
  final DateTime? usedAt;
  final String qrPayload;
  final String code;
  final Movie movie;
  final DateTime startsAt;
  final String language;
  final String cinema;
  final String room;
  final String format;
  final List<String> seats;
  final num total;
}

class EventItem {
  EventItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        title = j['title'] as String,
        type = j['type'] as String,
        description = j['description'] as String,
        startsAt = _d(j['startsAt']),
        endsAt = _dn(j['endsAt']),
        artPalette = j['artPalette'] as String?,
        imageUrl = (j['imageUrl'] ?? (j['movie'] as Map?)?['backdropUrl'] ?? (j['movie'] as Map?)?['posterUrl']) as String?,
        capacity = j['capacity'] as int?,
        cinemaId = j['cinemaId'] as int?,
        movieId = j['movieId'] as int?,
        cinema = (j['cinema'] as Map?)?['name'] as String?,
        movie = (j['movie'] as Map?)?['title'] as String?;
  final int id;
  final String title;
  final String type;
  final String description;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? artPalette;
  final String? imageUrl;
  final int? capacity;
  final int? cinemaId;
  final int? movieId;
  final String? cinema;
  final String? movie;

  static const typeLabels = {
    'festival': 'Festival',
    'premiere': 'Preestreno',
    'marathon': 'Maratón',
    'special': 'Función especial',
  };
  String get typeLabel => typeLabels[type] ?? type;
}

class NotificationItem {
  NotificationItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        type = j['type'] as String,
        title = j['title'] as String,
        body = j['body'] as String,
        data = (j['data'] as Map?)?.cast<String, dynamic>(),
        readAt = _dn(j['readAt']),
        createdAt = _d(j['createdAt']);
  final int id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  DateTime? readAt;
  final DateTime createdAt;
}

class AppUser {
  AppUser.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        fullName = j['fullName'] as String,
        email = j['email'] as String,
        role = j['role'] as String;
  final int id;
  final String fullName;
  final String email;
  final String role;
  bool get isAdmin => role == 'admin';
  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }
}

class Paged<T> {
  Paged(this.items, this.total, this.lastPage);
  final List<T> items;
  final int total;
  final int lastPage;
  static Paged<Movie> movies(dynamic json) => Paged(
        ((json['data'] ?? []) as List).map((m) => Movie.fromJson(m as Map<String, dynamic>)).toList(),
        (json['meta']?['total'] ?? 0) as int,
        (json['meta']?['lastPage'] ?? 1) as int,
      );
}

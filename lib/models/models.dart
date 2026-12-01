import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Data models backed by Firestore (users / reports / matches / chats /
/// notifications / stories). Each model has a `fromDoc` factory and, where
/// the app writes it, a `toMap` method.

enum ReportType { lost, found }

enum ReportStatus { open, matched, contactInitiated, resolved, closed }

/// pending → answered (correct answer, awaiting the finder) → verified
/// (finder approved, chat open) → resolved (returned).
/// dismissed: claimant said "not my item"; declined: finder rejected the claim.
enum MatchStatus { pending, answered, verified, dismissed, declined, resolved }

/// How an item category is matched.
enum ItemKind {
  /// Looks unique (bags, bottles, clothes): appearance counts most.
  distinctive,

  /// Mass-produced, identical-looking (phones, earbuds): place, time and
  /// description count more than looks.
  lookalike,

  /// Small generic items (keys, wallets, ID cards): place, time and the
  /// owner's description count most.
  generic,
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((v) => v.name == name, orElse: () => fallback);

DateTime _date(Object? v) => switch (v) {
      Timestamp t => t.toDate(),
      DateTime d => d,
      _ => DateTime.now(),
    };

extension ReportTypeX on ReportType {
  String get label => this == ReportType.lost ? 'Lost' : 'Found';
  Color get color => this == ReportType.lost ? AppColors.lost : AppColors.found;
  LinearGradient get gradient =>
      this == ReportType.lost ? AppGradients.lost : AppGradients.found;
  IconData get icon => this == ReportType.lost
      ? Icons.travel_explore_rounded
      : Icons.volunteer_activism_rounded;
  ReportType get opposite => this == ReportType.lost ? ReportType.found : ReportType.lost;
}

extension ReportStatusX on ReportStatus {
  String get label => switch (this) {
        ReportStatus.open => 'Open',
        ReportStatus.matched => 'Potential Match',
        ReportStatus.contactInitiated => 'Verified',
        ReportStatus.resolved => 'Resolved',
        ReportStatus.closed => 'Closed',
      };

  Color get color => switch (this) {
        ReportStatus.open => AppColors.sky,
        ReportStatus.matched => AppColors.ai,
        ReportStatus.contactInitiated => AppColors.found,
        ReportStatus.resolved => AppColors.teal,
        ReportStatus.closed => AppColors.textSecondary,
      };

  IconData get icon => switch (this) {
        ReportStatus.open => Icons.radar_rounded,
        ReportStatus.matched => Icons.auto_awesome_rounded,
        ReportStatus.contactInitiated => Icons.verified_rounded,
        ReportStatus.resolved => Icons.celebration_rounded,
        ReportStatus.closed => Icons.lock_outline_rounded,
      };

  /// 0..3 progress through Reported → Matched → Verified → Resolved.
  int get stage => switch (this) {
        ReportStatus.open => 0,
        ReportStatus.matched => 1,
        ReportStatus.contactInitiated => 2,
        ReportStatus.resolved || ReportStatus.closed => 3,
      };
}

class ItemCategory {
  final String name;
  final IconData icon;
  final Color color;

  /// Decides which matching weights apply.
  final ItemKind kind;

  const ItemCategory(this.name, this.icon, this.color, {this.kind = ItemKind.distinctive});
}

const categories = <ItemCategory>[
  ItemCategory('Backpack', Icons.backpack_rounded, Color(0xFF6366F1)),
  ItemCategory('Electronics', Icons.headphones_rounded, Color(0xFF0EA5E9),
      kind: ItemKind.lookalike),
  ItemCategory('Phone', Icons.smartphone_rounded, Color(0xFF8B5CF6), kind: ItemKind.lookalike),
  ItemCategory('Keys', Icons.key_rounded, Color(0xFFF59E0B), kind: ItemKind.generic),
  ItemCategory('Wallet', Icons.account_balance_wallet_rounded, Color(0xFFEC4899),
      kind: ItemKind.generic),
  ItemCategory('ID Card', Icons.badge_rounded, Color(0xFF14B8A6), kind: ItemKind.generic),
  ItemCategory('Bottle', Icons.water_drop_rounded, Color(0xFF22C55E)),
  ItemCategory('Clothing', Icons.checkroom_rounded, Color(0xFFF97316)),
  ItemCategory('Books', Icons.menu_book_rounded, Color(0xFFEF4444)),
  ItemCategory('Other', Icons.category_rounded, Color(0xFF64748B)),
];

ItemCategory categoryByName(String name) =>
    categories.firstWhere((c) => c.name == name, orElse: () => categories.last);

/// Campus spots offered as quick picks in the report form.
const popularPlaces = [
  'University Cafeteria',
  'Library',
  'Lecture Hall 4',
  'Sports Complex',
  'Main Gate Bus Stop',
  'Computer Lab 2',
  'Main Auditorium',
];

/// Best-effort swatch colour for a colour name the AI returned.
Color? colorForName(String name) {
  const named = {
    'black': Color(0xFF212529),
    'white': Color(0xFFF1F3F5),
    'grey': Color(0xFF868E96),
    'gray': Color(0xFF868E96),
    'silver': Color(0xFFADB5BD),
    'red': Color(0xFFE03131),
    'maroon': Color(0xFF862E2E),
    'pink': Color(0xFFE64980),
    'purple': Color(0xFF7048E8),
    'violet': Color(0xFF7048E8),
    'blue': Color(0xFF1C7ED6),
    'navy': Color(0xFF1E3A8A),
    'teal': Color(0xFF0CA678),
    'green': Color(0xFF2F9E44),
    'yellow': Color(0xFFFAB005),
    'gold': Color(0xFFD4A017),
    'orange': Color(0xFFF76707),
    'brown': Color(0xFF8B5A2B),
    'beige': Color(0xFFD8C3A5),
  };
  final lower = name.toLowerCase();
  for (final e in named.entries) {
    if (lower.contains(e.key)) return e.value;
  }
  return null;
}

class AiExtractedData {
  final String category;
  final String color;
  final String brand;
  final List<String> features;

  /// Where the data came from: [sourceGemini], [sourceFallback] or '' (unknown).
  final String source;

  static const sourceGemini = 'gemini';
  static const sourceFallback = 'fallback';

  const AiExtractedData({
    required this.category,
    required this.color,
    required this.brand,
    required this.features,
    this.source = '',
  });

  bool get fromFallback => source == sourceFallback;

  static const empty =
      AiExtractedData(category: 'Other', color: 'Unknown', brand: 'Unknown', features: []);

  factory AiExtractedData.fromMap(Map<String, dynamic>? m) {
    if (m == null) return empty;
    return AiExtractedData(
      category: (m['category'] as String?) ?? 'Other',
      color: (m['color'] as String?) ?? 'Unknown',
      brand: (m['brand'] as String?) ?? 'Unknown',
      features: [for (final f in (m['features'] as List?) ?? const []) '$f'],
      source: (m['source'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'category': category,
        'color': color,
        'brand': brand,
        'features': features,
        'source': source,
      };
}

class AppUser {
  final String userId;
  final String name;
  final String email;
  final String department;
  final String phone;
  final String program;
  final int semester;
  final DateTime createdAt;

  const AppUser({
    required this.userId,
    required this.name,
    required this.email,
    this.department = '',
    this.phone = '',
    this.program = 'BS-IT',
    this.semester = 1,
    required this.createdAt,
  });

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AppUser(
      userId: doc.id,
      name: (d['name'] as String?) ?? 'FindBack user',
      email: (d['email'] as String?) ?? '',
      department: (d['department'] as String?) ?? '',
      phone: (d['phone'] as String?) ?? '',
      program: (d['program'] as String?) ?? 'BS-IT',
      semester: (d['semester'] as num?)?.toInt() ?? 1,
      createdAt: _date(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'department': department,
        'phone': phone,
        'program': program,
        'semester': semester,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  String get initials =>
      name.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();

  /// "Abdullah Saleem" → "Abdullah S." for public credits.
  String get shortName {
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) return name;
    return '${parts.first} ${parts.last[0]}.';
  }
}

class Report {
  final String reportId;
  final ReportType type;
  final String userId;
  final String userName;
  final bool anonymous;
  final String title;
  final String category;
  final String description;
  final String locationLabel;
  final DateTime timestamp;
  final ReportStatus status;
  final AiExtractedData aiExtractedData;

  /// Small JPEG of the cover photo for lists. Full photos live in the
  /// `reports/{id}/photos/{index}` sub-collection ([photoCount] of them).
  final Uint8List? thumbnail;
  final int photoCount;

  /// Public question the claimant must answer (found reports only).
  /// The expected answer lives in a private sub-document.
  final String verificationQuestion;

  /// Lost reports only: the owner chose to keep photos off the public board.
  final bool hidePhotos;

  /// Users allowed to see this report's private details and photos besides
  /// the owner: the approved claimant (found reports) or the finder of a
  /// claimed item (lost reports).
  final List<String> approvedViewers;
  final Color? _photoTint;
  final DateTime createdAt;

  const Report({
    required this.reportId,
    required this.type,
    required this.userId,
    this.userName = '',
    this.anonymous = false,
    required this.title,
    required this.category,
    required this.description,
    required this.locationLabel,
    required this.timestamp,
    required this.status,
    required this.aiExtractedData,
    this.thumbnail,
    this.photoCount = 0,
    this.verificationQuestion = '',
    this.hidePhotos = false,
    this.approvedViewers = const [],
    Color? photoTint,
    required this.createdAt,
  }) : _photoTint = photoTint;

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final createdAt = _date(d['createdAt']);
    var status = _enumByName(ReportStatus.values, d['status'], ReportStatus.open);
    // Reports auto-expire after 30 days unless they were resolved.
    if (status.stage < 3 && DateTime.now().isAfter(createdAt.add(lifetime))) {
      status = ReportStatus.closed;
    }
    return Report(
      reportId: doc.id,
      type: _enumByName(ReportType.values, d['type'], ReportType.lost),
      userId: (d['userId'] as String?) ?? '',
      userName: (d['userName'] as String?) ?? '',
      anonymous: (d['anonymous'] as bool?) ?? false,
      title: (d['title'] as String?) ?? '',
      category: (d['category'] as String?) ?? 'Other',
      description: (d['description'] as String?) ?? '',
      locationLabel: (d['locationLabel'] as String?) ?? '',
      timestamp: _date(d['timestamp']),
      status: status,
      aiExtractedData: AiExtractedData.fromMap(d['aiExtractedData'] as Map<String, dynamic>?),
      thumbnail: (d['thumbnail'] as Blob?)?.bytes,
      photoCount: (d['photoCount'] as num?)?.toInt() ?? 0,
      verificationQuestion: (d['verificationQuestion'] as String?) ?? '',
      hidePhotos: (d['hidePhotos'] as bool?) ?? false,
      approvedViewers: [for (final v in (d['approvedViewers'] as List?) ?? const []) '$v'],
      createdAt: createdAt,
    );
  }

  /// The public document. Found items keep their description and photos out
  /// of it (they live in `private/details` and `photos`), so a would-be
  /// claimant can't copy what the real owner should know.
  Map<String, dynamic> toMap() => {
        'type': type.name,
        'userId': userId,
        'userName': userName,
        'anonymous': anonymous,
        'title': title,
        'category': category,
        'description': descriptionPublic ? description : '',
        'locationLabel': locationLabel,
        'timestamp': Timestamp.fromDate(timestamp),
        'status': status.name,
        'aiExtractedData': aiExtractedData.toMap(),
        'thumbnail': photosPublic && thumbnail != null ? Blob(thumbnail!) : null,
        'photoCount': photoCount,
        'verificationQuestion': verificationQuestion,
        'hidePhotos': hidePhotos,
        'approvedViewers': approvedViewers,
        'createdAt': Timestamp.fromDate(createdAt),
        'expiresAt': Timestamp.fromDate(expiresAt),
      };

  /// The private `reports/{id}/private/details` document.
  Map<String, dynamic> detailsMap() => {
        'description': description,
        'thumbnail': thumbnail == null ? null : Blob(thumbnail!),
      };

  /// Fills in private details loaded from `private/details`.
  Report withDetails(Map<String, dynamic>? d) => d == null
      ? this
      : copyWith(
          description: (d['description'] as String?) ?? description,
          thumbnail: (d['thumbnail'] as Blob?)?.bytes ?? thumbnail,
        );

  Report copyWith({
    String? title,
    String? category,
    String? description,
    String? locationLabel,
    DateTime? timestamp,
    ReportStatus? status,
    AiExtractedData? aiExtractedData,
    Uint8List? thumbnail,
    int? photoCount,
    String? verificationQuestion,
    bool? anonymous,
    bool? hidePhotos,
    List<String>? approvedViewers,
  }) =>
      Report(
        reportId: reportId,
        type: type,
        userId: userId,
        userName: userName,
        anonymous: anonymous ?? this.anonymous,
        title: title ?? this.title,
        category: category ?? this.category,
        description: description ?? this.description,
        locationLabel: locationLabel ?? this.locationLabel,
        timestamp: timestamp ?? this.timestamp,
        status: status ?? this.status,
        aiExtractedData: aiExtractedData ?? this.aiExtractedData,
        thumbnail: thumbnail ?? this.thumbnail,
        photoCount: photoCount ?? this.photoCount,
        verificationQuestion: verificationQuestion ?? this.verificationQuestion,
        hidePhotos: hidePhotos ?? this.hidePhotos,
        approvedViewers: approvedViewers ?? this.approvedViewers,
        createdAt: createdAt,
      );

  static const lifetime = Duration(days: 30);

  /// Lost items are public by default (it helps finders); found items never are.
  bool get photosPublic => type == ReportType.lost && !hidePhotos;
  bool get descriptionPublic => type == ReportType.lost;

  /// Whether [uid] may see the private details and photos.
  bool canView(String uid) => uid == userId || approvedViewers.contains(uid);

  /// Text a claimant can't see before approval (found items only).
  bool detailsHiddenFor(String uid) => type == ReportType.found && !canView(uid);

  DateTime get expiresAt => createdAt.add(lifetime);
  ItemCategory get cat => categoryByName(category);

  /// Swatch colour: explicit tint, else derived from the AI colour name.
  Color get photoTint => _photoTint ?? colorForName(aiExtractedData.color) ?? cat.color;

  /// Number of photo slides to show (at least one placeholder).
  int get slideCount => photoCount > 0 ? photoCount : 1;

  /// Name shown publicly on the board.
  String get displayName => anonymous || userName.isEmpty ? 'Anonymous' : userName;
}

class Match {
  final String matchId;
  final Report lostReport;
  final Report foundReport;
  final Map<String, double> scoreBreakdown; // 0..1 per factor
  final double finalScore; // 0..1
  final MatchStatus status;
  final String verificationQuestion;
  final int attempts;

  /// The claimant's (normalised) answer, shown to the finder for review.
  final String claimAnswer;

  const Match({
    required this.matchId,
    required this.lostReport,
    required this.foundReport,
    required this.scoreBreakdown,
    required this.finalScore,
    required this.status,
    required this.verificationQuestion,
    this.attempts = 0,
    this.claimAnswer = '',
  });

  /// Whether the claimant may chat / see the found item's details.
  bool get approved => status == MatchStatus.verified || status == MatchStatus.resolved;

  /// One match per person per found item, so attempts can't be reset by
  /// posting another lost report.
  static String idFor(String lostUserId, String foundReportId) =>
      '${lostUserId}_$foundReportId';

  static const factorOrder = [
    'Category',
    'Color',
    'Brand',
    'Features',
    'Description',
    'Location',
    'Time',
  ];

  static Map<String, double> breakdownFrom(Map<String, dynamic>? m) {
    final raw = m ?? const {};
    return {
      for (final k in factorOrder)
        if (raw[k] is num) k: (raw[k] as num).toDouble(),
    };
  }
}

class ChatThread {
  final String id;
  final String otherUserId;
  final String otherUserName;
  final String itemTitle;
  final String lastMessage;
  final DateTime lastTime;
  final int unread;
  final bool online;
  final String category;
  final bool resolved;

  const ChatThread({
    required this.id,
    this.otherUserId = '',
    required this.otherUserName,
    required this.itemTitle,
    required this.lastMessage,
    required this.lastTime,
    this.unread = 0,
    this.online = false,
    this.category = 'Other',
    this.resolved = false,
  });

  factory ChatThread.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc, String myUid) {
    final d = doc.data() ?? const {};
    final participants = [for (final p in (d['participants'] as List?) ?? const []) '$p'];
    final other = participants.firstWhere((p) => p != myUid, orElse: () => '');
    final names = (d['names'] as Map?) ?? const {};
    final unread = (d['unread'] as Map?) ?? const {};
    return ChatThread(
      id: doc.id,
      otherUserId: other,
      otherUserName: (names[other] as String?) ?? 'FindBack user',
      itemTitle: (d['itemTitle'] as String?) ?? '',
      lastMessage: (d['lastMessage'] as String?) ?? '',
      lastTime: _date(d['lastTime']),
      unread: (unread[myUid] as num?)?.toInt() ?? 0,
      category: (d['category'] as String?) ?? 'Other',
      resolved: (d['resolved'] as bool?) ?? false,
    );
  }
}

class ChatMessage {
  final String text;
  final bool mine;
  final DateTime time;

  const ChatMessage(this.text, {required this.mine, required this.time});

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc, String myUid) {
    final d = doc.data() ?? const {};
    return ChatMessage(
      (d['text'] as String?) ?? '',
      mine: d['senderId'] == myUid,
      time: _date(d['time']),
    );
  }
}

enum NotificationKind { match, claim, verified, message, expiry }

class AppNotification {
  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime time;
  final bool read;

  /// What the notification points at (any may be empty).
  final String reportId;
  final String chatId;
  final String matchId;

  const AppNotification({
    this.id = '',
    required this.kind,
    required this.title,
    required this.body,
    required this.time,
    this.read = false,
    this.reportId = '',
    this.chatId = '',
    this.matchId = '',
  });

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AppNotification(
      id: doc.id,
      kind: _enumByName(NotificationKind.values, d['kind'], NotificationKind.match),
      title: (d['title'] as String?) ?? '',
      body: (d['body'] as String?) ?? '',
      time: _date(d['time']),
      read: (d['read'] as bool?) ?? false,
      reportId: (d['reportId'] as String?) ?? '',
      chatId: (d['chatId'] as String?) ?? '',
      matchId: (d['matchId'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'kind': kind.name,
        'title': title,
        'body': body,
        'time': Timestamp.fromDate(time),
        'read': read,
        'reportId': reportId,
        'chatId': chatId,
        'matchId': matchId,
      };
}

/// "Reunited" success story shown on the home screen.
class SuccessStory {
  final String item;
  final String category;
  final String owner;
  final String finder;
  final String location;
  final Duration timeToReturn;

  const SuccessStory({
    required this.item,
    required this.category,
    required this.owner,
    required this.finder,
    required this.location,
    required this.timeToReturn,
  });

  factory SuccessStory.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return SuccessStory(
      item: (d['item'] as String?) ?? '',
      category: (d['category'] as String?) ?? 'Other',
      owner: (d['owner'] as String?) ?? '',
      finder: (d['finder'] as String?) ?? '',
      location: (d['location'] as String?) ?? '',
      timeToReturn: Duration(minutes: (d['minutesToReturn'] as num?)?.toInt() ?? 0),
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// UI-only models that mirror the Firestore structure in the proposal
/// (users / reports / matches). Backend wiring comes later.

enum ReportType { lost, found }

enum ReportStatus { open, matched, contactInitiated, resolved, closed }

enum MatchStatus { pending, verified, rejected, expired }

extension ReportTypeX on ReportType {
  String get label => this == ReportType.lost ? 'Lost' : 'Found';
  Color get color => this == ReportType.lost ? AppColors.lost : AppColors.found;
  LinearGradient get gradient =>
      this == ReportType.lost ? AppGradients.lost : AppGradients.found;
  IconData get icon => this == ReportType.lost
      ? Icons.travel_explore_rounded
      : Icons.volunteer_activism_rounded;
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

  /// Visually distinctive items lean on photo features; generic items
  /// (keys, wallets, ID cards) lean on location/time/description.
  final bool distinctive;

  const ItemCategory(this.name, this.icon, this.color, {this.distinctive = true});
}

const categories = <ItemCategory>[
  ItemCategory('Backpack', Icons.backpack_rounded, Color(0xFF6366F1)),
  ItemCategory('Electronics', Icons.headphones_rounded, Color(0xFF0EA5E9)),
  ItemCategory('Phone', Icons.smartphone_rounded, Color(0xFF8B5CF6)),
  ItemCategory('Keys', Icons.key_rounded, Color(0xFFF59E0B), distinctive: false),
  ItemCategory('Wallet', Icons.account_balance_wallet_rounded, Color(0xFFEC4899),
      distinctive: false),
  ItemCategory('ID Card', Icons.badge_rounded, Color(0xFF14B8A6), distinctive: false),
  ItemCategory('Bottle', Icons.water_drop_rounded, Color(0xFF22C55E)),
  ItemCategory('Clothing', Icons.checkroom_rounded, Color(0xFFF97316)),
  ItemCategory('Books', Icons.menu_book_rounded, Color(0xFFEF4444)),
  ItemCategory('Other', Icons.category_rounded, Color(0xFF64748B)),
];

ItemCategory categoryByName(String name) =>
    categories.firstWhere((c) => c.name == name, orElse: () => categories.last);

class AiExtractedData {
  final String category;
  final String color;
  final String brand;
  final List<String> features;

  const AiExtractedData({
    required this.category,
    required this.color,
    required this.brand,
    required this.features,
  });
}

class AppUser {
  final String userId;
  final String name;
  final String email;
  final String department;
  final DateTime createdAt;

  const AppUser({
    required this.userId,
    required this.name,
    required this.email,
    this.department = '',
    required this.createdAt,
  });

  String get initials =>
      name.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();
}

class Report {
  final String reportId;
  final ReportType type;
  final String userId;
  final String title;
  final String category;
  final String description;
  final String locationLabel;
  final DateTime timestamp;
  final ReportStatus status;
  final AiExtractedData aiExtractedData;
  final Color photoTint; // item colour – stand-in for real photos in the UI phase
  final int photoCount;
  final DateTime createdAt;

  const Report({
    required this.reportId,
    required this.type,
    required this.userId,
    required this.title,
    required this.category,
    required this.description,
    required this.locationLabel,
    required this.timestamp,
    required this.status,
    required this.aiExtractedData,
    required this.photoTint,
    this.photoCount = 1,
    required this.createdAt,
  });

  DateTime get expiresAt => createdAt.add(const Duration(days: 30));
  ItemCategory get cat => categoryByName(category);
}

class Match {
  final String matchId;
  final Report lostReport;
  final Report foundReport;
  final Map<String, double> scoreBreakdown; // 0..1 per factor
  final double finalScore; // 0..1
  final MatchStatus status;
  final String verificationQuestion;

  const Match({
    required this.matchId,
    required this.lostReport,
    required this.foundReport,
    required this.scoreBreakdown,
    required this.finalScore,
    required this.status,
    required this.verificationQuestion,
  });
}

class ChatThread {
  final String id;
  final String otherUserName;
  final String itemTitle;
  final String lastMessage;
  final DateTime lastTime;
  final int unread;
  final bool online;
  final String category;

  const ChatThread({
    required this.id,
    required this.otherUserName,
    required this.itemTitle,
    required this.lastMessage,
    required this.lastTime,
    this.unread = 0,
    this.online = false,
    this.category = 'Other',
  });
}

class ChatMessage {
  final String text;
  final bool mine;
  final DateTime time;

  const ChatMessage(this.text, {required this.mine, required this.time});
}

enum NotificationKind { match, verified, message, expiry }

class AppNotification {
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime time;
  final bool read;

  const AppNotification({
    required this.kind,
    required this.title,
    required this.body,
    required this.time,
    this.read = false,
  });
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
}

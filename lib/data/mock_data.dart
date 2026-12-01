import 'package:flutter/material.dart';

import '../models/models.dart';

/// Static sample data so every screen can be built and reviewed before
/// the backend is connected.
class MockData {
  static final now = DateTime.now();

  static final currentUser = AppUser(
    userId: 'u1',
    name: 'Abdullah Saleem',
    email: 'abdullah@student.bahria.edu.pk',
    department: 'BS-IT · Semester 6',
    createdAt: DateTime(2026, 9, 1),
  );

  static Report _r(
    String id,
    ReportType type,
    String title,
    String category,
    String description,
    String location,
    Duration ago,
    Color tint,
    AiExtractedData ai, {
    String userId = 'u9',
    ReportStatus status = ReportStatus.open,
    int photos = 1,
  }) =>
      Report(
        reportId: id,
        type: type,
        userId: userId,
        title: title,
        category: category,
        description: description,
        locationLabel: location,
        timestamp: now.subtract(ago),
        status: status,
        photoTint: tint,
        photoCount: photos,
        createdAt: now.subtract(ago - const Duration(minutes: 30)),
        aiExtractedData: ai,
      );

  // ───────────────────────── My reports
  static final lostBackpack = _r(
    'r1',
    ReportType.lost,
    'Black JanSport backpack',
    'Backpack',
    'Black JanSport backpack with a red keychain on the zip and a laptop sleeve inside. Has a small tear near the bottom.',
    'University Cafeteria',
    const Duration(hours: 20),
    const Color(0xFF343A40),
    const AiExtractedData(
      category: 'Backpack',
      color: 'Black',
      brand: 'JanSport',
      features: ['Red keychain', 'Laptop sleeve', 'Tear at bottom'],
    ),
    userId: 'u1',
    status: ReportStatus.matched,
    photos: 3,
  );

  static final lostKeys = _r(
    'r2',
    ReportType.lost,
    'Car keys with blue tag',
    'Keys',
    'Toyota car key and two house keys on a ring with a blue plastic tag.',
    'Library – 2nd Floor',
    const Duration(days: 3),
    const Color(0xFF1C7ED6),
    const AiExtractedData(
      category: 'Keys',
      color: 'Silver / Blue',
      brand: 'Toyota',
      features: ['Blue tag', '3 keys'],
    ),
    userId: 'u1',
  );

  static final foundBottle = _r(
    'r3',
    ReportType.found,
    'Green steel water bottle',
    'Bottle',
    'Green Milton steel bottle with stickers, found under a bench.',
    'Sports Complex',
    const Duration(days: 6),
    const Color(0xFF2F9E44),
    const AiExtractedData(
      category: 'Bottle',
      color: 'Green',
      brand: 'Milton',
      features: ['Stickers', 'Steel'],
    ),
    userId: 'u1',
    status: ReportStatus.resolved,
  );

  static final foundIdCard = _r(
    'r4',
    ReportType.found,
    'Student ID card – Engineering',
    'ID Card',
    'Bahria student card on a purple lanyard, found on a seat in the auditorium.',
    'Main Auditorium',
    const Duration(hours: 5),
    const Color(0xFF7048E8),
    const AiExtractedData(
      category: 'ID Card',
      color: 'White / Purple',
      brand: 'Bahria University',
      features: ['Purple lanyard', 'Photo ID'],
    ),
    userId: 'u1',
    status: ReportStatus.contactInitiated,
  );

  static final myReports = [lostBackpack, foundIdCard, lostKeys, foundBottle];

  // ───────────────────────── Found by others (match candidates + feed)
  static final foundBackpackA = _r(
    'f1',
    ReportType.found,
    'Black backpack with keychain',
    'Backpack',
    'Found a black backpack near the cafeteria entrance, has a red keychain.',
    'Cafeteria Entrance',
    const Duration(hours: 18),
    const Color(0xFF212529),
    const AiExtractedData(
      category: 'Backpack',
      color: 'Black',
      brand: 'JanSport',
      features: ['Red keychain', 'Laptop sleeve'],
    ),
    userId: 'u2',
    status: ReportStatus.matched,
    photos: 2,
  );

  static final foundBackpackB = _r(
    'f2',
    ReportType.found,
    'Dark grey school bag',
    'Backpack',
    'Dark grey bag left in Lecture Hall 4 after evening class.',
    'Lecture Hall 4',
    const Duration(hours: 14),
    const Color(0xFF495057),
    const AiExtractedData(
      category: 'Backpack',
      color: 'Dark Grey',
      brand: 'Unknown',
      features: ['Front pocket'],
    ),
    userId: 'u3',
  );

  static final foundBackpackC = _r(
    'f3',
    ReportType.found,
    'Black laptop bag',
    'Electronics',
    'Black laptop messenger bag found at the bus stop.',
    'Main Gate Bus Stop',
    const Duration(hours: 30),
    const Color(0xFF343A40),
    const AiExtractedData(
      category: 'Bag',
      color: 'Black',
      brand: 'Dell',
      features: ['Shoulder strap'],
    ),
    userId: 'u4',
  );

  static final foundPhone = _r(
    'f4',
    ReportType.found,
    'iPhone 13 in clear case',
    'Phone',
    'Midnight iPhone 13 with a clear case and a concert ticket tucked behind it. Screen is locked.',
    'Library – Ground Floor',
    const Duration(hours: 3),
    const Color(0xFF1E293B),
    const AiExtractedData(
      category: 'Phone',
      color: 'Midnight',
      brand: 'Apple',
      features: ['Clear case', 'Ticket inside case'],
    ),
    userId: 'u5',
  );

  static final foundWallet = _r(
    'f5',
    ReportType.found,
    'Brown leather wallet',
    'Wallet',
    'Brown bi-fold wallet with some cards. Found near the photocopy shop.',
    'Photocopy Shop',
    const Duration(hours: 7),
    const Color(0xFF8B5A2B),
    const AiExtractedData(
      category: 'Wallet',
      color: 'Brown',
      brand: 'Unknown',
      features: ['Bi-fold', 'Stitched edges'],
    ),
    userId: 'u6',
  );

  static final foundAirpods = _r(
    'f6',
    ReportType.found,
    'AirPods Pro case',
    'Electronics',
    'White AirPods Pro charging case with a small blue sticker on the back.',
    'Computer Lab 2',
    const Duration(days: 1, hours: 2),
    const Color(0xFFF1F3F5),
    const AiExtractedData(
      category: 'Earbuds',
      color: 'White',
      brand: 'Apple',
      features: ['Blue sticker'],
    ),
    userId: 'u7',
  );

  static final foundHoodie = _r(
    'f7',
    ReportType.found,
    'Navy blue hoodie',
    'Clothing',
    'Navy hoodie (size M) with a white university logo, left on the bleachers.',
    'Football Ground',
    const Duration(days: 2),
    const Color(0xFF1E3A8A),
    const AiExtractedData(
      category: 'Clothing',
      color: 'Navy',
      brand: 'Campus Store',
      features: ['Size M', 'White logo'],
    ),
    userId: 'u8',
  );

  static final foundBook = _r(
    'f8',
    ReportType.found,
    'Calculus textbook (Thomas)',
    'Books',
    'Thomas’ Calculus 14th edition, name written inside the cover, lots of highlighting.',
    'Block C – Room 12',
    const Duration(days: 2, hours: 5),
    const Color(0xFFDC2626),
    const AiExtractedData(
      category: 'Books',
      color: 'Red / White',
      brand: 'Pearson',
      features: ['Highlighted pages', 'Name inside'],
    ),
  );

  // ───────────────────────── Lost by others
  static final lostWatch = _r(
    'l1',
    ReportType.lost,
    'Silver Casio watch',
    'Other',
    'Silver Casio digital watch with a metal strap, probably fell off during sports.',
    'Sports Complex',
    const Duration(hours: 9),
    const Color(0xFFADB5BD),
    const AiExtractedData(
      category: 'Watch',
      color: 'Silver',
      brand: 'Casio',
      features: ['Metal strap', 'Digital'],
    ),
  );

  static final lostCharger = _r(
    'l2',
    ReportType.lost,
    'MacBook USB-C charger',
    'Electronics',
    'White 67W USB-C charger with a braided cable. Left plugged in at the study area.',
    'Study Lounge',
    const Duration(days: 1),
    const Color(0xFFE9ECEF),
    const AiExtractedData(
      category: 'Charger',
      color: 'White',
      brand: 'Apple',
      features: ['Braided cable', '67W'],
    ),
  );

  static final lostSpecs = _r(
    'l3',
    ReportType.lost,
    'Black glasses in red case',
    'Other',
    'Prescription glasses with thin black frames inside a red hard case.',
    'Mosque Area',
    const Duration(days: 2),
    const Color(0xFFC92A2A),
    const AiExtractedData(
      category: 'Glasses',
      color: 'Black / Red',
      brand: 'Ray-Ban',
      features: ['Red hard case'],
    ),
  );

  static final matches = [
    Match(
      matchId: 'm1',
      lostReport: lostBackpack,
      foundReport: foundBackpackA,
      scoreBreakdown: const {
        'Category': 1.0,
        'Color': 0.95,
        'Brand': 0.9,
        'Features': 0.85,
        'Description': 0.78,
      },
      finalScore: 0.91,
      status: MatchStatus.pending,
      verificationQuestion: 'What is attached to the zip of the backpack?',
    ),
    Match(
      matchId: 'm2',
      lostReport: lostBackpack,
      foundReport: foundBackpackB,
      scoreBreakdown: const {
        'Category': 1.0,
        'Color': 0.55,
        'Brand': 0.2,
        'Features': 0.3,
        'Description': 0.45,
      },
      finalScore: 0.62,
      status: MatchStatus.pending,
      verificationQuestion: 'What brand is the bag?',
    ),
    Match(
      matchId: 'm3',
      lostReport: lostBackpack,
      foundReport: foundBackpackC,
      scoreBreakdown: const {
        'Category': 0.6,
        'Color': 0.95,
        'Brand': 0.1,
        'Features': 0.2,
        'Description': 0.35,
      },
      finalScore: 0.44,
      status: MatchStatus.pending,
      verificationQuestion: 'What is inside the main compartment?',
    ),
  ];

  static final recentFound = [
    foundPhone,
    foundWallet,
    foundBackpackA,
    foundBackpackB,
    foundAirpods,
    foundBackpackC,
    foundHoodie,
    foundBook,
  ];

  static final recentLost = [lostWatch, lostCharger, lostSpecs];

  /// Everything visible on the public board.
  static final allPublic = [...recentFound, ...recentLost]
    ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  static const popularPlaces = [
    'University Cafeteria',
    'Library',
    'Lecture Hall 4',
    'Sports Complex',
    'Main Gate Bus Stop',
    'Computer Lab 2',
    'Main Auditorium',
  ];

  static const stories = [
    SuccessStory(
      item: 'Green steel water bottle',
      category: 'Bottle',
      owner: 'Manzer B.',
      finder: 'Abdullah S.',
      location: 'Sports Complex',
      timeToReturn: Duration(hours: 6),
    ),
    SuccessStory(
      item: 'Lab notebook',
      category: 'Books',
      owner: 'Hira K.',
      finder: 'Usman T.',
      location: 'Block C',
      timeToReturn: Duration(hours: 2),
    ),
    SuccessStory(
      item: 'Samsung Galaxy S23',
      category: 'Phone',
      owner: 'Ali R.',
      finder: 'Sana M.',
      location: 'Library',
      timeToReturn: Duration(minutes: 45),
    ),
  ];

  static final chats = [
    ChatThread(
      id: 'c1',
      otherUserName: 'Abdul Wahab',
      itemTitle: 'Black JanSport backpack',
      lastMessage: 'I can meet you at the cafeteria at 2pm.',
      lastTime: now.subtract(const Duration(minutes: 12)),
      unread: 2,
      online: true,
      category: 'Backpack',
    ),
    ChatThread(
      id: 'c3',
      otherUserName: 'Fatima Noor',
      itemTitle: 'Student ID card – Engineering',
      lastMessage: 'Yes that’s my card! Thank you so much 😊',
      lastTime: now.subtract(const Duration(hours: 2)),
      unread: 1,
      category: 'ID Card',
    ),
    ChatThread(
      id: 'c2',
      otherUserName: 'Manzer Bibi',
      itemTitle: 'Green steel water bottle',
      lastMessage: 'Thank you so much! Got it 🙏',
      lastTime: now.subtract(const Duration(days: 5)),
      category: 'Bottle',
    ),
  ];

  static final chatMessages = [
    ChatMessage('Hi! I think you found my backpack.',
        mine: true, time: now.subtract(const Duration(minutes: 40))),
    ChatMessage('Hey, yes – verification went through. It has the red keychain.',
        mine: false, time: now.subtract(const Duration(minutes: 35))),
    ChatMessage('That’s mine! Where can I collect it?',
        mine: true, time: now.subtract(const Duration(minutes: 30))),
    ChatMessage('I can meet you at the cafeteria at 2pm.',
        mine: false, time: now.subtract(const Duration(minutes: 12))),
  ];

  static final notifications = [
    AppNotification(
      kind: NotificationKind.message,
      title: 'New message from Abdul Wahab',
      body: 'I can meet you at the cafeteria at 2pm.',
      time: now.subtract(const Duration(minutes: 12)),
    ),
    AppNotification(
      kind: NotificationKind.match,
      title: 'New potential match (91%)',
      body: 'A found “Black backpack with keychain” closely matches your lost report.',
      time: now.subtract(const Duration(hours: 1)),
    ),
    AppNotification(
      kind: NotificationKind.verified,
      title: 'Claim verified on your found item',
      body: 'Fatima answered the question for “Student ID card” correctly.',
      time: now.subtract(const Duration(hours: 3)),
    ),
    AppNotification(
      kind: NotificationKind.expiry,
      title: 'Report expiring soon',
      body: '“Car keys with blue tag” will expire in 3 days.',
      time: now.subtract(const Duration(days: 1)),
      read: true,
    ),
    AppNotification(
      kind: NotificationKind.verified,
      title: 'Ownership verified',
      body: 'Your claim on “Green steel water bottle” was verified.',
      time: now.subtract(const Duration(days: 5)),
      read: true,
    ),
  ];
}

import 'package:findback/models/models.dart';
import 'package:findback/services/ai_service.dart';
import 'package:findback/services/matching.dart';
import 'package:flutter_test/flutter_test.dart';

Report _report(
  ReportType type,
  String title,
  String category,
  String description,
  AiExtractedData ai,
) =>
    Report(
      reportId: title,
      type: type,
      userId: 'u',
      title: title,
      category: category,
      description: description,
      locationLabel: 'Library',
      timestamp: DateTime(2026, 11, 1),
      status: ReportStatus.open,
      aiExtractedData: ai,
      createdAt: DateTime(2026, 11, 1),
    );

void main() {
  final lostBackpack = _report(
    ReportType.lost,
    'Black JanSport backpack',
    'Backpack',
    'Black JanSport backpack with a red keychain on the zip and a laptop sleeve inside.',
    const AiExtractedData(
        category: 'Backpack',
        color: 'Black',
        brand: 'JanSport',
        features: ['Red keychain', 'Laptop sleeve']),
  );
  final foundSame = _report(
    ReportType.found,
    'Black backpack with keychain',
    'Backpack',
    'Found a black backpack near the cafeteria, has a red keychain.',
    const AiExtractedData(
        category: 'Backpack',
        color: 'Black',
        brand: 'JanSport',
        features: ['Red keychain', 'Laptop sleeve']),
  );
  final foundOther = _report(
    ReportType.found,
    'Green steel water bottle',
    'Bottle',
    'Green Milton steel bottle with stickers.',
    const AiExtractedData(
        category: 'Bottle', color: 'Green', brand: 'Milton', features: ['Stickers']),
  );

  group('MatchScorer', () {
    test('same item scores as a strong match', () {
      final b = MatchScorer.breakdown(lostBackpack, foundSame);
      expect(b.keys, Match.factorOrder);
      expect(b['Category'], 1);
      expect(b['Brand'], 1);
      expect(MatchScorer.finalScore(lostBackpack, b), greaterThanOrEqualTo(0.8));
    });

    test('unrelated item falls below the save threshold', () {
      final b = MatchScorer.breakdown(lostBackpack, foundOther);
      expect(MatchScorer.finalScore(lostBackpack, b), lessThan(MatchScorer.minScore));
    });

    test('weights sum to 1 for every item kind and cover every factor', () {
      for (final w in [
        MatchScorer.distinctiveWeights,
        MatchScorer.lookalikeWeights,
        MatchScorer.genericWeights,
      ]) {
        expect(w.values.reduce((a, b) => a + b), closeTo(1, 1e-9));
        expect(w.keys.toSet(), Match.factorOrder.toSet());
      }
    });

    test('item kinds pick the right weights', () {
      expect(MatchScorer.weightsFor(categoryByName('Keys')), MatchScorer.genericWeights);
      expect(MatchScorer.weightsFor(categoryByName('Phone')), MatchScorer.lookalikeWeights);
      expect(MatchScorer.weightsFor(categoryByName('Backpack')), MatchScorer.distinctiveWeights);
    });

    test('location: same place beats a different one', () {
      expect(MatchScorer.location('Library', 'library'), 1);
      expect(MatchScorer.location('Library', 'Library – 2nd Floor'), 0.8);
      expect(MatchScorer.location('Library', 'Sports Complex'), 0);
      expect(MatchScorer.location('', 'Library'), 0.3);
    });

    test('time: found soon after losing is best, found before losing is not a match', () {
      final lost = DateTime(2026, 11, 10, 14);
      expect(MatchScorer.time(lost, lost.add(const Duration(hours: 2))), 1);
      expect(MatchScorer.time(lost, lost.add(const Duration(days: 5))), 0.6);
      expect(MatchScorer.time(lost, lost.subtract(const Duration(hours: 2))), 0.6);
      expect(MatchScorer.time(lost, lost.subtract(const Duration(days: 2))), 0);
    });

    test('identical-looking phones are told apart by place and time', () {
      Report phone(ReportType t, String place, DateTime when) => Report(
            reportId: '$t$place',
            type: t,
            userId: 'u',
            title: 'iPhone 13',
            category: 'Phone',
            description: 'Midnight iPhone 13 in a clear case',
            locationLabel: place,
            timestamp: when,
            status: ReportStatus.open,
            aiExtractedData: const AiExtractedData(
                category: 'Phone', color: 'Midnight', brand: 'Apple', features: ['Clear case']),
            createdAt: when,
          );
      final lost = phone(ReportType.lost, 'Library', DateTime(2026, 11, 10, 14));
      final near = phone(ReportType.found, 'Library', DateTime(2026, 11, 10, 15));
      final far = phone(ReportType.found, 'Sports Complex', DateTime(2026, 11, 2));
      double score(Report f) => MatchScorer.finalScore(lost, MatchScorer.breakdown(lost, f));
      expect(score(near), greaterThan(score(far) + 0.3));
    });
  });

  test('normalizeAnswer keeps only lowercase words', () {
    expect(normalizeAnswer('  Red  Keychain!! '), 'red keychain');
    expect(normalizeAnswer('A.B-c'), 'a b c');
  });

  test('AI fallback pulls colour and brand from the text', () {
    final ai = AiService.fallback(
      title: 'Black JanSport backpack',
      category: 'Backpack',
      description: 'Has a red keychain, laptop sleeve inside',
    );
    expect(ai.category, 'Backpack');
    expect(ai.color, contains('Black'));
    expect(ai.brand, 'JanSport');
    expect(ai.features, isNotEmpty);
  });
}

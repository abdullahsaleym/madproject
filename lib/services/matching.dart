import '../models/models.dart';

/// Explainable weighted match score between a lost and a found report.
///
/// finalScore = Σ (factor score × weight) over Category, Color, Brand,
/// Features, Description, Location and Time. The weights depend on the kind
/// of item ([ItemKind]): for look-alike and generic items (phones, keys) the
/// place, time and description matter more than appearance.
///
/// Scoring only uses data every signed-in user can read: a found item's
/// private description is replaced by its public title and AI features.
class MatchScorer {
  const MatchScorer._();

  static const distinctiveWeights = {
    'Category': 0.18,
    'Color': 0.17,
    'Brand': 0.15,
    'Features': 0.20,
    'Description': 0.10,
    'Location': 0.10,
    'Time': 0.10,
  };

  static const lookalikeWeights = {
    'Category': 0.15,
    'Color': 0.10,
    'Brand': 0.10,
    'Features': 0.15,
    'Description': 0.15,
    'Location': 0.20,
    'Time': 0.15,
  };

  static const genericWeights = {
    'Category': 0.15,
    'Color': 0.05,
    'Brand': 0.05,
    'Features': 0.10,
    'Description': 0.25,
    'Location': 0.20,
    'Time': 0.20,
  };

  /// Pairs below this score are not saved as matches.
  static const minScore = 0.40;

  static Map<String, double> weightsFor(ItemCategory c) => switch (c.kind) {
        ItemKind.distinctive => distinctiveWeights,
        ItemKind.lookalike => lookalikeWeights,
        ItemKind.generic => genericWeights,
      };

  /// Returns the per-factor breakdown (0..1 each).
  static Map<String, double> breakdown(Report lost, Report found) {
    final a = lost.aiExtractedData;
    final b = found.aiExtractedData;
    return {
      'Category': _category(lost, found),
      'Color': _overlap(_tokens(a.color), _tokens(b.color), unknownScore: 0.5),
      'Brand': _brand(a.brand, b.brand),
      'Features': _features(a.features, b.features),
      'Description': _overlap(
        _tokens('${lost.title} ${lost.description}'),
        _tokens('${found.title} ${b.features.join(' ')} ${b.color} ${b.brand}'),
      ),
      'Location': location(lost.locationLabel, found.locationLabel),
      'Time': time(lost.timestamp, found.timestamp),
    };
  }

  static double finalScore(Report lost, Map<String, double> breakdown) {
    final w = weightsFor(lost.cat);
    var total = 0.0;
    for (final e in breakdown.entries) {
      total += e.value * (w[e.key] ?? 0);
    }
    return double.parse(total.clamp(0, 1).toStringAsFixed(3));
  }

  /// Same place → 1; one name inside the other ("Library" / "Library – 2nd
  /// Floor") → 0.8; otherwise word overlap. Unknown → neutral 0.3.
  static double location(String lost, String found) {
    final a = lost.trim().toLowerCase(), b = found.trim().toLowerCase();
    if (a.isEmpty || b.isEmpty) return 0.3;
    if (a == b) return 1;
    if (a.contains(b) || b.contains(a)) return 0.8;
    return _overlap(_tokens(a), _tokens(b));
  }

  /// The item must be found after it was lost; the sooner, the better.
  static double time(DateTime lostAt, DateTime foundAt) {
    final gap = foundAt.difference(lostAt);
    if (gap < const Duration(hours: -6)) return 0; // found well before it was lost
    if (gap.isNegative) return 0.6; // small clock / memory slip
    if (gap <= const Duration(days: 1)) return 1;
    if (gap <= const Duration(days: 3)) return 0.8;
    if (gap <= const Duration(days: 7)) return 0.6;
    if (gap <= const Duration(days: 14)) return 0.4;
    if (gap <= const Duration(days: 30)) return 0.2;
    return 0;
  }

  static double _category(Report lost, Report found) {
    if (lost.category == found.category) return 1;
    // The AI's free-text category can still agree (e.g. "Earbuds" vs "Electronics").
    final ai = _overlap(_tokens(lost.aiExtractedData.category),
        _tokens(found.aiExtractedData.category));
    if (ai > 0) return 0.7;
    const related = {
      {'Electronics', 'Phone'},
      {'Backpack', 'Electronics'},
      {'Wallet', 'ID Card'},
    };
    final pair = {lost.category, found.category};
    if (related.any((r) => r.containsAll(pair))) return 0.5;
    return 0;
  }

  static double _brand(String a, String b) {
    final ta = _tokens(a), tb = _tokens(b);
    if (ta.isEmpty || tb.isEmpty) return 0.4; // unknown on either side: neutral
    if (ta.intersection(tb).isNotEmpty) return 1;
    return 0;
  }

  static double _features(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0.3;
    // Each feature on the lost side is credited by its best fuzzy match.
    var sum = 0.0;
    for (final fa in a) {
      var best = 0.0;
      for (final fb in b) {
        final s = _overlap(_tokens(fa), _tokens(fb));
        if (s > best) best = s;
      }
      sum += best;
    }
    return (sum / a.length).clamp(0, 1).toDouble();
  }

  /// Dice coefficient over token sets.
  static double _overlap(Set<String> a, Set<String> b, {double unknownScore = 0}) {
    if (a.isEmpty || b.isEmpty) return unknownScore;
    final common = a.intersection(b).length;
    return (2 * common) / (a.length + b.length);
  }

  static const _stop = {
    'a', 'an', 'the', 'and', 'or', 'with', 'of', 'in', 'on', 'at', 'to', 'for', 'near',
    'it', 'its', 'is', 'was', 'has', 'have', 'my', 'i', 'found', 'lost', 'some', 'small',
    'unknown', 'none', 'n', 'from', 'by', 'this', 'that', 'inside', 'left', 'floor',
  };

  static Set<String> _tokens(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((t) => t.length > 1 && !_stop.contains(t))
      .map(_stem)
      .toSet();

  // Tiny stemmer so "keys"/"key", "stickers"/"sticker" agree.
  static String _stem(String t) =>
      t.length > 3 && t.endsWith('s') && !t.endsWith('ss') ? t.substring(0, t.length - 1) : t;
}

/// Normalises a verification answer the same way the security rules expect:
/// lowercase letters/digits separated by single spaces.
String normalizeAnswer(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// Stage 1 of the AI pipeline: extract an item's characteristics from its
/// photos and text with Gemini (via Firebase AI Logic).
class AiService {
  AiService._();
  static final instance = AiService._();

  static const model = 'gemini-3.5-flash-lite';

  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: model,
    generationConfig: GenerationConfig(
      temperature: 0.2,
      responseMimeType: 'application/json',
      responseSchema: Schema.object(properties: {
        'category': Schema.enumString(
          enumValues: [for (final c in categories) c.name],
          description: 'Best matching category for the item.',
        ),
        'color': Schema.string(
            description: 'Main colour(s), e.g. "Black" or "Silver / Blue". "Unknown" if unclear.'),
        'brand': Schema.string(
            description: 'Brand or maker if visible or stated, otherwise "Unknown".'),
        'features': Schema.array(
          items: Schema.string(),
          description: 'Up to 5 short distinguishing features (stickers, damage, '
              'attachments, contents), 1–4 words each.',
        ),
      }),
    ),
  );

  // ── Quota protection (free Gemini Developer API tier) ──────────────────
  // Flash-Lite has the most generous free quota. On top of that the app:
  //  • sends at most [maxPhotos] already-compressed photos per request,
  //  • spaces requests at least [minGap] apart (stays under the per-minute limit),
  //  • retries once when Google reports it is busy or rate-limited,
  //  • stops calling after [sessionCap] requests per app session,
  // and falls back to text extraction instead of failing.
  static const maxPhotos = 2;
  static const minGap = Duration(seconds: 5);
  static const sessionCap = 40;

  int _calls = 0;
  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _queue = Future.value();

  /// Whether more AI calls are allowed in this session.
  bool get hasBudget => _calls < sessionCap;

  /// Returns the extracted data. Falls back to a text-only heuristic if the
  /// AI call fails (offline, quota, model unavailable), so reporting never
  /// gets stuck. `source` on the result says which one was used.
  Future<AiExtractedData> extract({
    required ReportType type,
    required String title,
    required String category,
    required String description,
    required List<Uint8List> photos,
  }) async {
    AiExtractedData textOnly() =>
        fallback(title: title, category: category, description: description);
    if (!hasBudget) {
      debugPrint('AI session cap reached, using text fallback');
      return textOnly();
    }

    final prompt = TextPart(
      'You help a university lost & found app. Describe this ${type.label.toLowerCase()} '
      'item so it can be matched with other reports. Use the photos when present; '
      'otherwise rely on the text.\n'
      'Title: $title\nUser-selected category: $category\nDescription: $description',
    );
    final content = [
      Content.multi([
        prompt,
        for (final p in photos.take(maxPhotos)) InlineDataPart(_mimeOf(p), p),
      ]),
    ];

    for (var attempt = 1; attempt <= 2; attempt++) {
      try {
        final response = await _throttled(() => _model.generateContent(content));
        final json = jsonDecode(response.text ?? '{}') as Map<String, dynamic>;
        final data = AiExtractedData.fromMap(json);
        debugPrint('AI extraction OK ($model, ${photos.take(maxPhotos).length} photo(s), '
            'call $_calls/$sessionCap)');
        return AiExtractedData(
          category: data.category,
          color: data.color.isEmpty ? 'Unknown' : data.color,
          brand: data.brand.isEmpty ? 'Unknown' : data.brand,
          features: data.features.take(5).toList(),
          source: AiExtractedData.sourceGemini,
        );
      } catch (e) {
        final busy = RegExp(r'429|503|RESOURCE_EXHAUSTED|UNAVAILABLE|overloaded|rate',
                caseSensitive: false)
            .hasMatch('$e');
        if (busy && attempt == 1 && hasBudget) {
          debugPrint('AI busy, retrying once: $e');
          await Future.delayed(const Duration(seconds: 6));
          continue;
        }
        debugPrint('AI extraction failed, using text fallback: $e');
        return textOnly();
      }
    }
    return textOnly();
  }

  /// Runs [call] after any earlier request, at least [minGap] after the last one.
  Future<T> _throttled<T>(Future<T> Function() call) {
    final result = _queue.then((_) async {
      final wait = minGap - DateTime.now().difference(_lastCall);
      if (wait > Duration.zero) await Future.delayed(wait);
      _lastCall = DateTime.now();
      _calls++;
      return call();
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Rule-based extraction from the user's own words.
  static AiExtractedData fallback({
    required String title,
    required String category,
    required String description,
  }) {
    final text = '$title. $description';
    const colours = [
      'black', 'white', 'grey', 'gray', 'silver', 'red', 'pink', 'purple', 'blue', 'navy',
      'green', 'yellow', 'gold', 'orange', 'brown', 'beige', 'teal', 'maroon',
    ];
    final lower = text.toLowerCase();
    final colour = colours.where(lower.contains).map(_title).take(2).join(' / ');
    final brand = RegExp(r'\b([A-Z][a-zA-Z]+)\b')
        .allMatches(title)
        .map((m) => m.group(1)!)
        .firstWhere((w) => !colours.contains(w.toLowerCase()), orElse: () => 'Unknown');
    final features = description
        .split(RegExp(r'[,.;]| and | with '))
        .map((s) => s.trim())
        .where((s) => s.length >= 3 && s.split(' ').length <= 5)
        .take(4)
        .toList();
    return AiExtractedData(
      category: category,
      color: colour.isEmpty ? 'Unknown' : colour,
      brand: brand,
      features: features,
      source: AiExtractedData.sourceFallback,
    );
  }

  static String _title(String s) => s[0].toUpperCase() + s.substring(1);

  static String _mimeOf(Uint8List b) {
    if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50) return 'image/png';
    if (b.length > 11 && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}

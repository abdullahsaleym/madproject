import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'ai_service.dart';
import 'auth_service.dart';
import 'match_service.dart';
import 'report_pipeline.dart';
import 'report_service.dart';

/// Background upkeep that runs once per signed-in session:
///  • retries Gemini for a few of my reports whose AI step fell back to text
///    (capped so it can't eat the free quota), and
///  • re-runs matching for my open reports, so pairs missed earlier (or
///    reported while matching was unavailable) are still found.
class MaintenanceService {
  MaintenanceService._();
  static final instance = MaintenanceService._();

  static const maxAiRetries = 3;

  String? _ranFor;

  Future<void> runOnce() async {
    final uid = AuthService.instance.uid;
    if (_ranFor == uid) return;
    _ranFor = uid;
    try {
      final reports = (await ReportService.instance.mineOnce())
          .where((r) => r.status == ReportStatus.open || r.status == ReportStatus.matched)
          .toList();
      var aiRetries = 0;
      var newMatches = 0;
      for (var r in reports) {
        r = await ReportService.instance.withDetails(r);
        if (r.aiExtractedData.fromFallback &&
            aiRetries < maxAiRetries &&
            AiService.instance.hasBudget) {
          aiRetries++;
          final ai = await AiService.instance.extract(
            type: r.type,
            title: r.title,
            category: r.category,
            description: r.description,
            photos: await ReportService.instance.allPhotos(r),
          );
          if (ai.source == AiExtractedData.sourceGemini) {
            r = r.copyWith(aiExtractedData: ai, category: chooseCategory(r.category, ai));
            await ReportService.instance.update(r);
          }
        }
        newMatches += (await MatchService.instance.runFor(r)).length;
      }
      debugPrint('Maintenance: ${reports.length} open report(s), '
          '$aiRetries AI retr${aiRetries == 1 ? 'y' : 'ies'}, $newMatches new match(es)');
    } catch (e) {
      debugPrint('Maintenance failed: $e');
      _ranFor = null; // try again next time the shell opens
    }
  }
}

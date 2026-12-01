import 'dart:typed_data';

import '../models/models.dart';
import 'ai_service.dart';
import 'auth_service.dart';
import 'match_service.dart';
import 'matching.dart';
import 'photo_codec.dart';
import 'report_service.dart';

/// Everything the report form collects before submission.
class ReportDraft {
  final ReportType type;
  final String title;
  final String category;
  final String description;
  final String location;
  final DateTime when;
  final bool anonymous;

  /// Lost reports: keep photos off the public board.
  final bool hidePhotos;
  final String verificationQuestion;
  final String verificationAnswer;

  /// All photos, cover first (in edit mode this includes the existing ones).
  final List<Uint8List> photos;

  /// Edit mode: whether photos were added or removed.
  final bool photosChanged;

  /// Set when editing an existing report.
  final Report? original;

  const ReportDraft({
    required this.type,
    required this.title,
    required this.category,
    required this.description,
    required this.location,
    required this.when,
    required this.anonymous,
    this.hidePhotos = false,
    this.verificationQuestion = '',
    this.verificationAnswer = '',
    this.photos = const [],
    this.photosChanged = true,
    this.original,
  });
}

/// "Other" is a weak choice for matching; adopt Gemini's category if it found one.
String chooseCategory(String userCategory, AiExtractedData ai) =>
    userCategory == 'Other' &&
            ai.source == AiExtractedData.sourceGemini &&
            categories.any((c) => c.name == ai.category)
        ? ai.category
        : userCategory;

/// The steps shown on the AI analysis screen, in order.
enum PipelineStep { upload, extract, compare, rank }

class PipelineResult {
  final Report report;
  final List<Match> newMatches;
  const PipelineResult(this.report, this.newMatches);
}

/// Upload → extract characteristics (Gemini) → save → compare & rank.
Future<PipelineResult> runReportPipeline(
  ReportDraft d, {
  void Function(PipelineStep step)? onStep,
}) async {
  final reports = ReportService.instance;
  final id = d.original?.reportId ?? reports.newRef().id;

  // The public copy of a found report has no description/thumbnail; load them.
  final original = d.original == null ? null : await reports.withDetails(d.original!);
  // Unchanged photos in edit mode are kept as stored (no re-encode, no re-save).
  final keepPhotos = original != null && !d.photosChanged;

  onStep?.call(PipelineStep.upload);
  final encoded = keepPhotos ? <EncodedPhoto>[] : [for (final p in d.photos) await PhotoCodec.encode(p)];
  final full = keepPhotos ? d.photos : [for (final e in encoded) e.full];
  final thumbnail = keepPhotos
      ? original.thumbnail
      : (encoded.isEmpty ? null : encoded.first.thumb);

  onStep?.call(PipelineStep.extract);
  // Save Gemini quota: an edit that changes neither photos nor what the item
  // is reuses the earlier result (unless that was only the text fallback).
  final reuseAi = keepPhotos &&
      original.title == d.title &&
      original.description == d.description &&
      original.category == d.category &&
      !original.aiExtractedData.fromFallback;
  final ai = reuseAi
      ? original.aiExtractedData
      : await AiService.instance.extract(
          type: d.type,
          title: d.title,
          category: d.category,
          description: d.description,
          photos: full,
        );
  final category = chooseCategory(d.category, ai);

  onStep?.call(PipelineStep.compare);
  final answer = normalizeAnswer(d.verificationAnswer);
  Report report;
  if (original != null) {
    report = original.copyWith(
      title: d.title,
      category: category,
      description: d.description,
      locationLabel: d.location,
      timestamp: d.when,
      anonymous: d.anonymous,
      hidePhotos: d.hidePhotos,
      thumbnail: thumbnail,
      photoCount: keepPhotos ? original.photoCount : full.length,
      aiExtractedData: ai,
      verificationQuestion:
          d.verificationQuestion.isEmpty ? original.verificationQuestion : d.verificationQuestion,
    );
    await reports.update(report, verificationAnswer: answer);
    if (!keepPhotos) {
      await reports.savePhotos(id, full, previousCount: original.photoCount);
    }
  } else {
    final user = await AuthService.instance.loadCurrentUser();
    final now = DateTime.now();
    report = Report(
      reportId: id,
      type: d.type,
      userId: user.userId,
      userName: user.name,
      anonymous: d.anonymous,
      title: d.title,
      category: category,
      description: d.description,
      locationLabel: d.location,
      timestamp: d.when,
      status: ReportStatus.open,
      aiExtractedData: ai,
      thumbnail: thumbnail,
      photoCount: full.length,
      verificationQuestion: d.verificationQuestion,
      hidePhotos: d.hidePhotos,
      createdAt: now,
    );
    await reports.save(report, verificationAnswer: answer);
    await reports.savePhotos(id, full);
  }

  onStep?.call(PipelineStep.rank);
  final matches = await MatchService.instance.runFor(report);
  return PipelineResult(report, matches);
}

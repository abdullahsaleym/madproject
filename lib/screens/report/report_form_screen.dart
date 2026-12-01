import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/models.dart';
import '../../services/report_pipeline.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'ai_analysis_screen.dart';

/// Shared form for reporting (or editing) a lost or found item.
class ReportFormScreen extends StatefulWidget {
  final ReportType type;

  /// When set, the form opens in edit mode pre-filled with this report.
  final Report? initial;

  const ReportFormScreen({super.key, required this.type, this.initial});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _description = TextEditingController(text: widget.initial?.description);
  late final _location = TextEditingController(text: widget.initial?.locationLabel);
  final _question = TextEditingController();
  final _answer = TextEditingController();

  /// Up to 3 photos, cover first. In edit mode the existing ones are loaded.
  final List<Uint8List> _photoList = [];
  bool _loadingPhotos = false;
  bool _photosChanged = false;
  late String? _category = widget.initial?.category;
  late DateTime _when = widget.initial?.timestamp ?? DateTime.now();
  late bool _anonymous = widget.initial?.anonymous ?? false;
  late bool _hidePhotos = widget.initial?.hidePhotos ?? false;

  int get _photos => _photoList.length;

  bool get _isLost => widget.type == ReportType.lost;
  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    if (widget.initial case final r? when r.photoCount > 0) {
      _loadingPhotos = true;
      ReportService.instance.allPhotos(r).then((photos) {
        if (!mounted) return;
        setState(() {
          _photoList.insertAll(0, photos);
          _loadingPhotos = false;
        });
      }, onError: (_) {
        if (mounted) setState(() => _loadingPhotos = false);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _location, _question, _answer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (date == null) return;
    setState(() => _when = DateTime(date.year, date.month, date.day, _when.hour, _when.minute));
  }

  Future<void> _pickTime() async {
    final time =
        await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time == null) return;
    setState(() => _when = DateTime(_when.year, _when.month, _when.day, time.hour, time.minute));
  }

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: AppColors.sky),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.accent),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker()
          .pickImage(source: source, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _photoList.add(bytes);
          _photosChanged = true;
        });
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Couldn’t open the camera or gallery.',
            icon: Icons.no_photography_rounded, color: AppColors.lost);
      }
    }
  }

  void _submit() {
    if (_loadingPhotos) return;
    if (_photos == 0) {
      showSnack(context, 'Add at least one photo so AI can analyse the item.',
          icon: Icons.add_a_photo_rounded, color: AppColors.warning);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final draft = ReportDraft(
      type: widget.type,
      title: _title.text.trim(),
      category: _category ?? 'Other',
      description: _description.text.trim(),
      location: _location.text.trim(),
      when: _when,
      anonymous: _anonymous,
      hidePhotos: _isLost && _hidePhotos,
      verificationQuestion: _question.text.trim(),
      verificationAnswer: _answer.text.trim(),
      photos: List.of(_photoList),
      photosChanged: !_editing || _photosChanged,
      original: widget.initial,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AiAnalysisScreen(draft: draft)),
    );
  }

  double get _progress {
    var done = 0;
    if (_photos > 0) done++;
    if (_title.text.trim().isNotEmpty) done++;
    if (_category != null) done++;
    if (_description.text.trim().length >= 10) done++;
    if (_location.text.trim().isNotEmpty) done++;
    return done / 5;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.type.color;
    return Scaffold(
      body: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            GradientHeader(
              gradient: widget.type.gradient,
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BackButton(color: Colors.white),
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            _editing
                                ? 'Edit ${widget.type.label.toLowerCase()} report'
                                : 'Report ${widget.type.label.toLowerCase()} item',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(
                          _isLost
                              ? 'We’ll compare it with found items and alert you of matches.'
                              : 'Thanks for helping! We’ll notify the likely owner.',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: _progress,
                                  minHeight: 8,
                                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${(_progress * 100).round()}%',
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section(
                    1,
                    'Photos',
                    'Add 1–3 clear photos · AI reads them',
                    Icons.photo_camera_rounded,
                    AppColors.sky,
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          Expanded(child: _photoSlot(i)),
                          if (i < 2) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                  _section(
                    2,
                    'What is it?',
                    _isLost ? 'Name and category' : 'Public title and category',
                    Icons.sell_rounded,
                    AppColors.accent,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _title,
                          decoration: InputDecoration(
                            hintText:
                                _isLost ? 'e.g. Black JanSport backpack' : 'e.g. Black backpack',
                            helperText: _isLost
                                ? null
                                : 'Shown publicly – keep it vague. Don’t mention brands, '
                                    'stickers, sizes or anything an owner should prove.',
                            helperMaxLines: 2,
                            prefixIcon: const Icon(Icons.label_rounded),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 5,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.82,
                          children: [for (final c in categories) _categoryTile(c)],
                        ),
                      ],
                    ),
                  ),
                  _section(
                    3,
                    _isLost ? 'Details' : 'Private details',
                    _isLost
                        ? 'Colour, brand, stickers, scratches, contents…'
                        : '🔒 Only you and the approved owner will see this and the photos',
                    Icons.description_rounded,
                    AppColors.ai,
                    TextFormField(
                      controller: _description,
                      maxLines: 4,
                      maxLength: 300,
                      decoration: const InputDecoration(
                        hintText: 'The more details, the better the AI match.',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 10) ? 'Add a few more details' : null,
                    ),
                  ),
                  _section(
                    4,
                    _isLost ? 'Where & when did you lose it?' : 'Where & when did you find it?',
                    'Approximate is fine',
                    Icons.place_rounded,
                    AppColors.lost,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _location,
                          decoration: const InputDecoration(
                            hintText: 'e.g. University Cafeteria',
                            prefixIcon: Icon(Icons.place_rounded),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final p in popularPlaces)
                              ActionChip(
                                avatar: const Icon(Icons.history_rounded, size: 16),
                                label: Text(p, style: const TextStyle(fontSize: 12)),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => _location.text = p),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _pickerTile(Icons.event_rounded, AppColors.sky, 'Date',
                                  formatDate(_when), _pickDate),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _pickerTile(Icons.schedule_rounded, AppColors.ai,
                                  'Time', formatTime(_when), _pickTime),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_isLost)
                    _section(
                      5,
                      'Verification question',
                      'Only the real owner should know the answer. Never shown publicly.',
                      Icons.verified_user_rounded,
                      AppColors.found,
                      Column(
                        children: [
                          TextFormField(
                            controller: _question,
                            decoration: const InputDecoration(
                              hintText: 'e.g. What is attached to the zip?',
                              prefixIcon: Icon(Icons.help_rounded),
                            ),
                            validator: (v) => !_editing && (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _answer,
                            decoration: InputDecoration(
                              hintText: _editing
                                  ? 'New expected answer (leave blank to keep)'
                                  : 'Expected answer',
                              helperText: 'Keep it to a word or two, e.g. “keychain”. '
                                  'A claim passes if it contains this.',
                              helperMaxLines: 2,
                              prefixIcon: const Icon(Icons.key_rounded),
                            ),
                            validator: (v) => !_editing && (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ],
                      ),
                    ),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: SwitchListTile(
                      value: _anonymous,
                      onChanged: (v) => setState(() => _anonymous = v),
                      secondary: const IconBox(Icons.visibility_off_rounded,
                          color: AppColors.textSecondary, size: 38),
                      title: const Text('Post anonymously',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Hide your name on the public board',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  if (_isLost) ...[
                    const SizedBox(height: 10),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: SwitchListTile(
                        value: _hidePhotos,
                        onChanged: (v) => setState(() => _hidePhotos = v),
                        secondary: const IconBox(Icons.hide_image_rounded,
                            color: AppColors.textSecondary, size: 38),
                        title: const Text('Hide my photos',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text(
                            'Only finders reviewing your claim will see them',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  GradientButton(
                    gradient: widget.type.gradient,
                    onPressed: _submit,
                    icon: _editing ? Icons.save_rounded : Icons.auto_awesome_rounded,
                    label: _editing ? 'Save & re-run matching' : 'Submit & analyse with AI',
                  ),
                  const SizedBox(height: 10),
                  Text('Reports auto-expire after 30 days.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(int n, String title, String hint, IconData icon, Color color, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SoftCard(
        shadowColor: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: AppGradients.of(color),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(hint, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Text('$n',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: color.withValues(alpha: 0.25))),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _categoryTile(ItemCategory c) {
    final sel = _category == c.name;
    return GestureDetector(
      onTap: () => setState(() => _category = c.name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: sel ? AppGradients.of(c.color) : null,
          color: sel ? null : c.color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(14),
          boxShadow: sel ? AppShadows.glow(c.color) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(c.icon, color: sel ? Colors.white : c.color, size: 24),
            const SizedBox(height: 4),
            Text(c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: sel ? Colors.white : AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _pickerTile(
      IconData icon, Color color, String label, String value, VoidCallback onTap) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoSlot(int i) {
    final filled = i < _photos;
    final c = (_category != null ? categoryByName(_category!).color : widget.type.color);
    final photo = filled ? _photoList[i] : null;
    if (_loadingPhotos && i < widget.initial!.photoCount) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: AppGradients.of(c),
          ),
          child: const Center(
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: GestureDetector(
        // Tap an empty slot to add a photo, a filled slot to remove it.
        onTap: () => filled
            ? setState(() {
                _photoList.removeAt(i);
                _photosChanged = true;
              })
            : _addPhoto(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: filled ? AppGradients.of(c) : null,
            color: filled ? null : AppColors.sky.withValues(alpha: 0.06),
            border: Border.all(
              color: filled ? Colors.transparent : AppColors.sky.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: filled
              ? Stack(
                  children: [
                    Positioned.fill(
                      child: Image.memory(photo!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                              child:
                                  Icon(Icons.image_rounded, color: Colors.white, size: 36))),
                    ),
                    if (i == 0)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Cover',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.black38, shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(i == 0 ? Icons.add_a_photo_rounded : Icons.add_rounded,
                        color: AppColors.sky),
                    if (i == 0) ...[
                      const SizedBox(height: 4),
                      const Text('Add photo',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.sky,
                              fontWeight: FontWeight.w700)),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

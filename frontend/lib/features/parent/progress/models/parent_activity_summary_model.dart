import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Cleaned representation of a dominant category / emerging domain chip.
@immutable
class ActivityCategoryTag {
  final String code;
  final String name;
  final double? score;
  final String? kidLabel;

  const ActivityCategoryTag({
    required this.code,
    required this.name,
    this.score,
    this.kidLabel,
  });
}

/// Ability-specific metadata extracted from `interpretation`
/// (`total_questions`, `total_correct`, `effort_badge`) without exposing raw keys.
@immutable
class AbilityAttemptHighlights {
  final int? totalCorrect;
  final int? totalQuestions;
  final String? effortBadge;

  const AbilityAttemptHighlights({
    this.totalCorrect,
    this.totalQuestions,
    this.effortBadge,
  });

  bool get hasAny =>
      (totalCorrect != null && totalQuestions != null && totalQuestions! > 0) ||
      (effortBadge != null && effortBadge!.isNotEmpty);
}

/// Structured per-domain observation derived from `details[]`.
@immutable
class ActivityDomainFinding {
  final String code;
  final String title;
  final double? score;
  final int? rank;
  final String observation;
  final String? leadIn;
  final List<String> bullets;

  const ActivityDomainFinding({
    required this.code,
    required this.title,
    required this.observation,
    this.score,
    this.rank,
    this.leadIn,
    this.bullets = const [],
  });

  bool get hasBullets => leadIn != null && bullets.isNotEmpty;
}

/// Actionable parent guidance line derived from explicit guidance fields
/// or stimulation sentences inside the activity result data.
@immutable
class ActivityGuidanceItem {
  final String? domainTitle;
  final String? domainCode;
  final String text;

  const ActivityGuidanceItem({
    required this.text,
    this.domainTitle,
    this.domainCode,
  });
}

/// Clean internal view-model extracted from raw Laravel activity result JSON.
///
/// Decouples raw backend payloads (`Map`, JSON string, stringified Dart `Map`,
/// nulls, or malformed types) from Parent Mode UI presentation so technical
/// metadata (`{note: ..., top_kid_labels: [...]}`) never leaks directly.
@immutable
class ParentActivitySummaryModel {
  final String moduleType;
  final String sectionTitle;
  final String? mainSummary;
  final String? note;
  final List<String> topKidLabels;
  final List<ActivityCategoryTag> dominantCategories;
  final AbilityAttemptHighlights? abilityHighlights;
  final List<ActivityDomainFinding> findings;
  final List<ActivityGuidanceItem> guidanceItems;
  final String? fallbackDescription;

  const ParentActivitySummaryModel({
    required this.moduleType,
    required this.sectionTitle,
    this.mainSummary,
    this.note,
    this.topKidLabels = const [],
    this.dominantCategories = const [],
    this.abilityHighlights,
    this.findings = const [],
    this.guidanceItems = const [],
    this.fallbackDescription,
  });

  bool get hasHighlights => topKidLabels.isNotEmpty || dominantCategories.isNotEmpty;

  bool get hasFindings => findings.isNotEmpty;

  bool get hasGuidance => guidanceItems.isNotEmpty;

  bool get hasAbilityHighlights => abilityHighlights?.hasAny == true;

  /// Whether compact mode (`ParentActivitySummaryPanel(compact: true)`)
  /// has at least one visible element to render.
  bool get hasCompactContent =>
      (mainSummary != null && mainSummary!.isNotEmpty) ||
      (note != null && note!.isNotEmpty) ||
      topKidLabels.isNotEmpty ||
      hasAbilityHighlights;

  bool get hasAnyContent =>
      hasCompactContent ||
      hasHighlights ||
      hasFindings ||
      hasGuidance ||
      (fallbackDescription != null && fallbackDescription!.isNotEmpty);

  factory ParentActivitySummaryModel.fromResultMap(Map<String, dynamic> result) {
    return ActivitySummaryParser.parse(result);
  }
}

/// Defensive parser & sanitizer converting raw `ChildActivityResult` payloads
/// into clean, human-readable [ParentActivitySummaryModel] instances.
class ActivitySummaryParser {
  ActivitySummaryParser._();

  static const Set<String> _placeholderTokens = {
    'null',
    'undefined',
    'nan',
    'none',
    'n/a',
    '{}',
    '[]',
    '[object object]',
    '()',
  };

  static final RegExp _rawTechnicalKeyRegex = RegExp(
    r'(?:^|[\s,{])(?:"|\x27)?(?:top_kid_labels|total_questions|total_correct|effort_badge|raw_score|max_score|normalized_score|summary_json|meta_json|result_meta)(?:"|\x27)?\s*:',
    caseSensitive: false,
  );

  static final RegExp _rawBracedMetadataRegex = RegExp(
    r'\{\s*(?:"|\x27)?[a-zA-Z_][a-zA-Z0-9_]*(?:"|\x27)?\s*:',
  );

  static final RegExp _sentenceSplitRegex = RegExp(r'(?<=[.!?])\s+');

  static final RegExp _guidancePrefixRegex = RegExp(
    r'^(?:orang\s+tua\s+dapat|cocok\s+distimulasi|stimulasi\s+(?:dengan|melalui)|dukung\s+(?:dengan|melalui)|ajak\s+(?:anak|terlibat|bermain|mencoba)|sediakan\s+|coba\s+ajak|latih\s+dengan|perkuat\s+(?:dengan|melalui)|disarankan\s+|rekomendasi\s*:|saran\s*:|gunakan\s+hasil\s+ini)',
    caseSensitive: false,
  );

  static final RegExp _inlineBoldRegex = RegExp(r'\*\*([^*]+)\*\*');
  static final RegExp _inlineItalicRegex = RegExp(r'\*([^*]+)\*');
  static final RegExp _inlineCodeRegex = RegExp(r'`([^`]+)`');
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');

  // Preposition anchors first so "menunjukkan rasa ingin tahu tinggi terhadap A, B, dan C"
  // splits after "terhadap" rather than "menunjukkan".
  static final List<RegExp> _bulletLeadPatterns = [
    RegExp(r'^(.+?\b(?:terhadap|pada|melalui|lewat|meliputi|seperti|berupa))\s+(.+?)\.?$', caseSensitive: false),
    RegExp(r'^(.+?\b(?:senang|menyukai|gemar|menunjukkan))\s+(.+?)\.?$', caseSensitive: false),
  ];

  static String resolveSectionTitle(String moduleType) {
    return switch (moduleType) {
      'interest_exploration' => 'Gambaran Minat Anak',
      'interest_132' => 'Temuan Eksplorasi Minat',
      'personality' => 'Ringkasan Kebiasaan & Karakter',
      'ability_challenge' || 'academic_bank' || 'question_bank' => 'Ringkasan Perkembangan Kemampuan',
      _ => 'Hasil Aktivitas Anak',
    };
  }

  /// Parses an entire Laravel activity result payload safely without throwing
  /// even on null, empty, stringified, or malformed fields.
  static ParentActivitySummaryModel parse(Map<String, dynamic> result) {
    final moduleType = sanitizeCode(result['module_type'])?.toLowerCase() ?? '';
    final sectionTitle = resolveSectionTitle(moduleType);

    final mainSummary = sanitizeDisplayText(result['parent_summary']) ??
        sanitizeDisplayText(result['summary']);

    // Extract structured interpretation metadata from multiple possible shapes.
    final metaMap = <String, dynamic>{};
    String? plainInterpretationText;

    void absorbStructuredSource(dynamic source, {bool allowPlainText = false}) {
      if (source == null) return;
      if (source is Map) {
        for (final entry in source.entries) {
          final key = entry.key?.toString().trim();
          if (key != null && key.isNotEmpty && !metaMap.containsKey(key)) {
            metaMap[key] = entry.value;
          }
        }
        return;
      }
      if (source is String) {
        final trimmed = source.trim();
        if (trimmed.isEmpty) return;

        final decoded = _tryDecodeStructuredMap(trimmed);
        if (decoded != null) {
          for (final entry in decoded.entries) {
            if (!metaMap.containsKey(entry.key)) {
              metaMap[entry.key] = entry.value;
            }
          }
          return;
        }

        if (allowPlainText) {
          final clean = sanitizeDisplayText(trimmed);
          if (clean != null && plainInterpretationText == null) {
            plainInterpretationText = clean;
          }
        }
      }
    }

    absorbStructuredSource(result['interpretation'], allowPlainText: true);
    absorbStructuredSource(result['metadata']);
    absorbStructuredSource(result['meta']);

    // Resolve `note` cleanly.
    String? note = sanitizeDisplayText(metaMap['note']) ??
        sanitizeDisplayText(metaMap['catatan']) ??
        sanitizeDisplayText(metaMap['summary_note']) ??
        sanitizeDisplayText(metaMap['context_note']) ??
        sanitizeDisplayText(result['note']);

    // Resolve `top_kid_labels` strictly from label metadata (never fabricated when empty).
    final topKidLabels = extractStringList(
      metaMap['top_kid_labels'] ??
          metaMap['kid_labels'] ??
          metaMap['labels'] ??
          metaMap['emerging_labels'] ??
          result['top_kid_labels'],
    );

    // Resolve ability attempt metadata (`total_questions`, `total_correct`, `effort_badge`).
    final totalQuestions = _parsePositiveInt(
      metaMap['total_questions'] ?? result['total_questions'] ?? result['answered_count'],
    );
    final totalCorrect = _parseNonNegativeInt(
      metaMap['total_correct'] ?? result['total_correct'] ?? result['correct_count'],
    );
    final effortBadge = sanitizeDisplayText(metaMap['effort_badge']) ??
        sanitizeDisplayText(result['effort_badge']);

    final abilityHighlights = AbilityAttemptHighlights(
      totalCorrect: totalCorrect,
      totalQuestions: totalQuestions,
      effortBadge: effortBadge,
    );

    // Resolve dominant categories / emerging domains.
    final dominantCategories = _extractDominantCategories(
      result['dominant_categories'] ?? result['emerging_domains'],
    );

    // Prepare guidance collection with case-insensitive deduplication.
    final guidanceItems = <ActivityGuidanceItem>[];
    final seenGuidance = <String>{};

    void addGuidance(String? raw, {String? domainTitle, String? domainCode}) {
      final clean = sanitizeDisplayText(raw);
      if (clean == null) return;
      final normalizedKey = clean.toLowerCase();
      if (seenGuidance.add(normalizedKey)) {
        guidanceItems.add(
          ActivityGuidanceItem(
            text: clean,
            domainTitle: domainTitle,
            domainCode: domainCode,
          ),
        );
      }
    }

    // Absorb explicit guidance / recommendation fields if provided.
    for (final candidate in [
      metaMap['parent_guidance'],
      metaMap['guidance'],
      metaMap['recommendation'],
      metaMap['suggestion'],
      metaMap['home_tip'],
      metaMap['home_tips'],
      result['parent_guidance'],
      result['guidance'],
      result['home_tip'],
      result['home_tips'],
      result['recommendation_text'],
    ]) {
      if (candidate is List) {
        for (final item in candidate) {
          if (item is Map) {
            addGuidance(
              item['text']?.toString() ?? item['description']?.toString() ?? item['title']?.toString(),
              domainTitle: sanitizeDisplayText(item['domain_name'] ?? item['domain']),
              domainCode: sanitizeCode(item['domain_code'] ?? item['code']),
            );
          } else {
            addGuidance(item?.toString());
          }
        }
      } else if (candidate is String) {
        addGuidance(candidate);
      }
    }

    // If `interpretation` was a genuine plain human sentence (non-JSON/non-Map),
    // route guidance sentences to guidance callout and descriptive notes to `note`.
    if (plainInterpretationText != null) {
      if (_isGuidanceSentence(plainInterpretationText!)) {
        addGuidance(plainInterpretationText);
      } else {
        note ??= plainInterpretationText;
      }
    }

    // Avoid duplicating `note` when identical to `mainSummary`.
    if (note != null &&
        mainSummary != null &&
        note.toLowerCase() == mainSummary.toLowerCase()) {
      note = null;
    }

    // Extract per-domain findings from `details` (or `session_domain_breakdown`).
    final findings = _extractDomainFindings(
      rawDetails: result['details'] ?? result['session_domain_breakdown'] ?? result['dimensions'],
      onGuidanceExtracted: (text, domainTitle, domainCode) {
        addGuidance(text, domainTitle: domainTitle, domainCode: domainCode);
      },
    );

    // Optional clean fallback description only if not duplicating summary/note/guidance.
    String? fallbackDescription = sanitizeDisplayText(result['description']);
    if (fallbackDescription == null) {
      final kidFeedback = sanitizeDisplayText(result['kid_feedback']);
      final hasStructuredBody = note != null || findings.isNotEmpty || guidanceItems.isNotEmpty;
      if (kidFeedback != null && !hasStructuredBody) {
        fallbackDescription = kidFeedback;
      }
    }
    if (fallbackDescription != null) {
      final key = fallbackDescription.toLowerCase();
      if (key == mainSummary?.toLowerCase() ||
          key == note?.toLowerCase() ||
          seenGuidance.contains(key)) {
        fallbackDescription = null;
      }
    }

    return ParentActivitySummaryModel(
      moduleType: moduleType,
      sectionTitle: sectionTitle,
      mainSummary: mainSummary,
      note: note,
      topKidLabels: topKidLabels,
      dominantCategories: dominantCategories,
      abilityHighlights: abilityHighlights.hasAny ? abilityHighlights : null,
      findings: findings,
      guidanceItems: guidanceItems,
      fallbackDescription: fallbackDescription,
    );
  }

  /// Sanitizes a text field for safe parent-facing rendering.
  /// Returns `null` for null, non-strings, placeholders (`null`, `undefined`, `{}`),
  /// raw serialized maps/arrays, Dart default `Instance of ...`, or technical key dumps.
  static String? sanitizeDisplayText(dynamic value) {
    if (value == null || value is Map || value is List || value is bool || value is num) {
      return null;
    }
    var text = value.toString().trim();
    if (text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (_placeholderTokens.contains(lower)) return null;
    if (lower.startsWith('instance of ')) return null;
    if ((text.startsWith('{') && text.endsWith('}')) ||
        (text.startsWith('[') && text.endsWith(']'))) {
      return null;
    }
    if (_rawBracedMetadataRegex.hasMatch(text)) return null;
    if (_rawTechnicalKeyRegex.hasMatch(text)) return null;

    // Strip leftover inline Markdown emphasis (e.g. `(*hands-on*)` -> `(hands-on)`).
    text = text.replaceAllMapped(_inlineBoldRegex, (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(_inlineItalicRegex, (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(_inlineCodeRegex, (m) => m.group(1) ?? '');
    text = text.replaceAll(_multiSpaceRegex, ' ').trim();

    if (text.isEmpty || _placeholderTokens.contains(text.toLowerCase())) {
      return null;
    }
    return text;
  }

  /// Extracts a deduplicated, clean list of readable labels from Lists,
  /// JSON array strings, Dart list strings (`[A, B]`), or single strings.
  static List<String> extractStringList(dynamic raw) {
    if (raw == null) return const [];

    final collected = <String>[];
    final seen = <String>{};

    void addCandidate(dynamic item) {
      if (item == null || item is bool || item is num || item is List) return;
      String? label;
      if (item is Map) {
        label = sanitizeDisplayText(
          item['kid_label'] ?? item['label'] ?? item['name'] ?? item['title'],
        );
      } else if (item is String) {
        label = sanitizeDisplayText(_stripQuotes(item));
      }
      if (label != null && seen.add(label.toLowerCase())) {
        collected.add(label);
      }
    }

    if (raw is List) {
      for (final item in raw) {
        addCandidate(item);
      }
      return collected;
    }

    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return const [];
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            for (final item in decoded) {
              addCandidate(item);
            }
            return collected;
          }
        } catch (_) {
          // Fall back to bracket-aware splitting for Dart `List.toString()` strings.
        }
        final inner = trimmed.substring(1, trimmed.length - 1).trim();
        if (inner.isEmpty) return const [];
        for (final part in _splitTopLevel(inner, ',')) {
          addCandidate(part);
        }
        return collected;
      }

      // Single clean label string (never splits natural strings with `&`).
      addCandidate(trimmed);
    }

    return collected;
  }

  static String? sanitizeCode(dynamic value) {
    if (value == null || value is Map || value is List) return null;
    final text = value.toString().trim();
    if (text.isEmpty || _placeholderTokens.contains(text.toLowerCase())) return null;
    return text;
  }

  static List<ActivityCategoryTag> _extractDominantCategories(dynamic raw) {
    if (raw is! List) return const [];
    final tags = <ActivityCategoryTag>[];
    final seen = <String>{};

    for (final item in raw) {
      if (item is! Map) continue;
      final name = sanitizeDisplayText(item['name'] ?? item['domain_name'] ?? item['title']);
      if (name == null) continue;
      final code = sanitizeCode(item['code'] ?? item['domain_code']) ?? '';
      final kidLabel = sanitizeDisplayText(item['kid_label']);
      final score = _parseDouble(item['score'] ?? item['interest_score'] ?? item['normalized_score']);

      final key = '${code.toLowerCase()}|${name.toLowerCase()}';
      if (seen.add(key)) {
        tags.add(ActivityCategoryTag(code: code, name: name, score: score, kidLabel: kidLabel));
      }
    }
    return tags;
  }

  static List<ActivityDomainFinding> _extractDomainFindings({
    required dynamic rawDetails,
    required void Function(String text, String? domainTitle, String? domainCode) onGuidanceExtracted,
  }) {
    if (rawDetails is! List) return const [];

    final parsedRows = <Map<String, dynamic>>[];
    for (final item in rawDetails) {
      if (item is Map) {
        parsedRows.add(Map<String, dynamic>.from(item));
      }
    }
    if (parsedRows.isEmpty) return const [];

    // Respect explicit rank if present, preserving existing order otherwise.
    final indexed = parsedRows.asMap().entries.toList();
    indexed.sort((a, b) {
      final ra = _parsePositiveInt(a.value['rank']);
      final rb = _parsePositiveInt(b.value['rank']);
      if (ra != null && rb != null && ra != rb) return ra.compareTo(rb);
      return a.key.compareTo(b.key);
    });

    final hasPositiveScores = indexed.any((entry) {
      final s = _parseDouble(
        entry.value['normalized_score'] ?? entry.value['interest_score'] ?? entry.value['score'],
      );
      return s != null && s > 0;
    });

    final findings = <ActivityDomainFinding>[];
    final seenFindings = <String>{};
    var extractedGuidanceDomains = 0;

    for (final entry in indexed) {
      final d = entry.value;
      final code = sanitizeCode(d['domain_code'] ?? d['code']) ?? '';
      final title = sanitizeDisplayText(
            d['domain_name'] ?? d['name'] ?? d['domain'] ?? d['title'] ?? d['dimension_name'],
          ) ??
          '';
      final score = _parseDouble(d['normalized_score'] ?? d['interest_score'] ?? d['score']);
      final rank = _parsePositiveInt(d['rank']);

      final rawText = sanitizeDisplayText(
        d['interpretation'] ?? d['interpretation_description'] ?? d['description'] ?? d['summary'],
      );
      if (rawText == null) continue;

      final sentences = rawText
          .split(_sentenceSplitRegex)
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final observationParts = <String>[];
      final domainGuidanceParts = <String>[];

      if (sentences.length >= 2) {
        for (var i = 0; i < sentences.length; i++) {
          final sentence = sentences[i];
          if (i > 0 && _isGuidanceSentence(sentence)) {
            domainGuidanceParts.add(sentence);
          } else {
            observationParts.add(sentence);
          }
        }
      } else {
        observationParts.add(rawText);
      }

      // Extract stimulation tips into the dedicated parent guidance callout for up to 3
      // top-ranked (or positive-score) domains so the callout stays focused without dropping data.
      final eligibleForCallout = domainGuidanceParts.isNotEmpty &&
          extractedGuidanceDomains < 3 &&
          (!hasPositiveScores || score == null || score > 0);

      String finalObservation;
      if (eligibleForCallout) {
        extractedGuidanceDomains++;
        for (final tip in domainGuidanceParts) {
          onGuidanceExtracted(
            tip,
            title.isNotEmpty ? title : null,
            code.isNotEmpty ? code : null,
          );
        }
        finalObservation = observationParts.join(' ');
      } else {
        // Keep full original text inside the finding when not extracted to the callout
        // so zero historical data is ever silently omitted.
        finalObservation = rawText;
      }

      final dedupKey = '${title.toLowerCase()}|${finalObservation.toLowerCase()}';
      if (!seenFindings.add(dedupKey)) continue;

      // Only convert clean single-sentence enumerations into scannable bullets (no invented words).
      final bulletSplit =
          observationParts.length == 1 && (eligibleForCallout || domainGuidanceParts.isEmpty)
              ? _extractNaturalBullets(finalObservation)
              : null;

      findings.add(
        ActivityDomainFinding(
          code: code,
          title: title,
          score: score,
          rank: rank,
          observation: finalObservation,
          leadIn: bulletSplit?.leadIn,
          bullets: bulletSplit?.bullets ?? const [],
        ),
      );
    }

    return findings;
  }

  /// Splits a natural Indonesian enumeration (e.g. "Anak senang menemukan pola,
  /// memecahkan teka-teki berurutan, dan memahami aturan permainan.") into
  /// a lead-in line and verbatim bullet items without inventing any new content.
  static ({String leadIn, List<String> bullets})? _extractNaturalBullets(String sentence) {
    final trimmed = sentence.trim();
    if (!trimmed.contains(',')) return null;

    for (final pattern in _bulletLeadPatterns) {
      final match = pattern.firstMatch(trimmed);
      if (match == null) continue;

      final leadRaw = match.group(1)?.trim() ?? '';
      final tailRaw = match.group(2)?.trim() ?? '';
      if (leadRaw.length < 8 || tailRaw.length < 12 || !tailRaw.contains(',')) {
        continue;
      }

      final segments = tailRaw
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (segments.length < 2) continue;

      final items = <String>[];
      for (var i = 0; i < segments.length; i++) {
        var seg = segments[i];
        if (i == segments.length - 1) {
          final strippedLeading = seg.replaceFirst(
            RegExp(r'^(?:dan|atau)\s+', caseSensitive: false),
            '',
          );
          if (strippedLeading != seg) {
            seg = strippedLeading.trim();
          } else if (segments.length == 2) {
            final conjSplit = seg.split(RegExp(r'\s+(?:dan|atau)\s+', caseSensitive: false));
            if (conjSplit.length == 2) {
              items.add(conjSplit[0].trim());
              seg = conjSplit[1].trim();
            }
          }
        }
        seg = seg.replaceFirst(RegExp(r'[.;]+$'), '').trim();
        if (seg.isNotEmpty) {
          items.add(seg);
        }
      }

      if (items.length < 3 || items.length > 6) continue;
      final validLengths = items.every((e) => e.length >= 4 && e.length <= 90);
      if (!validLengths) continue;

      final capitalized = items.map(_capitalizeFirst).toList(growable: false);
      return (leadIn: '$leadRaw:', bullets: capitalized);
    }
    return null;
  }

  static String _capitalizeFirst(String input) {
    if (input.isEmpty) return input;
    return input[0].toUpperCase() + input.substring(1);
  }

  static bool _isGuidanceSentence(String sentence) {
    return _guidancePrefixRegex.hasMatch(sentence.trim());
  }

  /// Attempts to decode a JSON object string OR a stringified Dart `Map.toString()`
  /// payload like `{note: ..., top_kid_labels: [Label A, Label B]}`.
  static Map<String, dynamic>? _tryDecodeStructuredMap(String trimmed) {
    if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;

    // 1. Valid JSON string.
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Proceed to Dart Map.toString() fallback.
    }

    // 2. Dart Map.toString() fallback (bracket-aware key scanner so commas inside `note` survive).
    final inner = trimmed.substring(1, trimmed.length - 1).trim();
    if (inner.isEmpty) return const <String, dynamic>{};

    final keyMatches = <({String key, int keyStart, int valueStart})>[];
    final keyPattern = RegExp(r'^(?:"|\x27)?([a-zA-Z_][a-zA-Z0-9_]*)(?:"|\x27)?\s*:\s*');

    var depth = 0;
    var atEntryBoundary = true;
    for (var i = 0; i < inner.length; i++) {
      final ch = inner[i];
      if (ch == '[' || ch == '{') {
        depth++;
        atEntryBoundary = false;
        continue;
      }
      if (ch == ']' || ch == '}') {
        if (depth > 0) depth--;
        atEntryBoundary = false;
        continue;
      }
      if (depth == 0 && ch == ',') {
        atEntryBoundary = true;
        continue;
      }
      if (depth == 0 && atEntryBoundary) {
        if (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') {
          continue;
        }
        final match = keyPattern.firstMatch(inner.substring(i));
        if (match != null) {
          final key = match.group(1)!;
          keyMatches.add((
            key: key,
            keyStart: i,
            valueStart: i + match.end,
          ));
          i += match.end - 1;
        }
        atEntryBoundary = false;
      }
    }

    if (keyMatches.isEmpty) return null;

    final parsed = <String, dynamic>{};
    for (var idx = 0; idx < keyMatches.length; idx++) {
      final current = keyMatches[idx];
      var valueEnd = idx + 1 < keyMatches.length ? keyMatches[idx + 1].keyStart : inner.length;
      var rawValue = inner.substring(current.valueStart, valueEnd).trim();
      if (rawValue.endsWith(',')) {
        rawValue = rawValue.substring(0, rawValue.length - 1).trim();
      }
      if (rawValue.startsWith('[') && rawValue.endsWith(']')) {
        parsed[current.key] = extractStringList(rawValue);
      } else {
        parsed[current.key] = _stripQuotes(rawValue);
      }
    }
    return parsed;
  }

  static List<String> _splitTopLevel(String input, String delimiter) {
    final result = <String>[];
    var depth = 0;
    var start = 0;
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch == '[' || ch == '{') depth++;
      if ((ch == ']' || ch == '}') && depth > 0) depth--;
      if (depth == 0 && ch == delimiter) {
        result.add(input.substring(start, i).trim());
        start = i + 1;
      }
    }
    if (start <= input.length) {
      result.add(input.substring(start).trim());
    }
    return result;
  }

  static String _stripQuotes(String input) {
    final t = input.trim();
    if (t.length >= 2 &&
        ((t.startsWith('"') && t.endsWith('"')) || (t.startsWith("'") && t.endsWith("'")))) {
      return t.substring(1, t.length - 1).trim();
    }
    return t;
  }

  static int? _parsePositiveInt(dynamic value) {
    final parsed = _parseNonNegativeInt(value);
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static int? _parseNonNegativeInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value >= 0 ? value : null;
    if (value is num) return value >= 0 ? value.round() : null;
    final parsed = int.tryParse(value.toString().trim());
    return (parsed != null && parsed >= 0) ? parsed : null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }
}

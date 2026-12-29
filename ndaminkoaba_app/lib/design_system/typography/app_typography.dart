import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../colors/app_colors.dart';

/// Headings use Noto Serif and everything else Noto Sans: a calm editorial
/// pairing from a family designed for broad character coverage, which matters
/// for Ewondo letters such as ɛ, ɔ, ə, ŋ and their tone marks. Each style names
/// its font explicitly so it also applies to widgets that do not inherit the
/// app's text theme.
class AppTypography {
  AppTypography._();

  /// Andika, shipped inside the app so lesson text reads the same offline.
  static const lessonFontFamily = 'Andika';

  /// Used wherever a downloaded font lacks a letter or has not arrived.
  static const fallback = [lessonFontFamily];

  static TextStyle _withFallback(TextStyle style) =>
      style.copyWith(fontFamilyFallback: fallback);

  static final display = _withFallback(GoogleFonts.notoSerif(
    fontSize: 36,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  ));

  static final h1 = _withFallback(GoogleFonts.notoSerif(
    fontSize: 30,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  ));

  static final h2 = _withFallback(GoogleFonts.notoSerif(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  ));

  static final title = _withFallback(GoogleFonts.notoSans(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  ));

  static final body = _withFallback(GoogleFonts.notoSans(
    fontSize: 16,
    color: AppColors.textPrimary,
  ));

  static final caption = _withFallback(GoogleFonts.notoSans(
    fontSize: 13,
    color: AppColors.textSecondary,
  ));

  /// Reading typeface for lesson content prose — Andika (SIL International's
  /// literacy-focused typeface) rather than the fonts used everywhere
  /// else, chosen specifically for its clarity with the extended Latin
  /// characters and diacritics used in African-language orthographies like
  /// Ewondo's. Paired with [lessonBodyStrong] for markdown-authored Ewondo
  /// words within the text.
  static const lessonBody = TextStyle(
    fontFamily: lessonFontFamily,
    fontSize: 17,
    height: 1.6,
    color: AppColors.textPrimary,
  );

  /// Same family/size as [lessonBody], bolded and tinted brand-green — the
  /// style markdown's `**word**` emphasis renders as, so an Ewondo word
  /// stands out as unmistakably bold *and* on-brand, not just heavier black
  /// text.
  static const lessonBodyStrong = TextStyle(
    fontFamily: lessonFontFamily,
    fontSize: 17,
    height: 1.6,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  /// Tabular-figure numerals for anything digits line up against — the
  /// daily-minutes ring's "6/10", pronunciation accuracy percentages, badge
  /// progress counts — so the digits don't jitter in width as they change.
  static final numeric = _withFallback(GoogleFonts.notoSans(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: const [FontFeature.tabularFigures()],
  ));
}

import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';

/// Il colore della qualità di un oggetto in WoW (grigio, bianco, verde,
/// blu, viola, arancione): gli stessi del gioco e del sito.
Color qualityColor(String quality) => switch (quality) {
  'legendary' => AppColors.qualityLegendary,
  'epic' => AppColors.qualityEpic,
  'rare' => AppColors.qualityRare,
  'uncommon' => AppColors.qualityUncommon,
  'poor' => AppColors.qualityPoor,
  _ => AppColors.qualityCommon,
};

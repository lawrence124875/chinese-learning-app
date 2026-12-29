import '../data/repositories/word_repository.dart';
import '../domain/models/word_item.dart';
import '../l10n/app_localizations.dart';

/// 內建教材（TBCL 1–7 級）的顯示名稱依介面語言翻譯；自訂教材顯示使用者取的名字。
String datasetName(WordDataset d, AppLocalizations l) {
  final level = d.builtIn ? TbclWordRepository.levelOf(d.id) : null;
  return level == null
      ? d.name
      : l.datasetNameTbcl(level.toString(), d.items.length.toString());
}

String datasetShortName(WordDataset d, AppLocalizations l) {
  final level = d.builtIn ? TbclWordRepository.levelOf(d.id) : null;
  return level == null ? d.shortName : l.datasetShortTbcl(level.toString());
}

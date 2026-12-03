import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/l10n.dart';
import '../../core/ui/feedback.dart';

/// PDF (chek, shartnoma) ni yuklab olib, qurilmadagi dastur bilan ochish.
Future<void> openPdf(ApiClient api, String path, String fileName) async {
  await runAction(() async {
    final bytes = await api.bytes(path);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    final r = await OpenFilex.open(file.path, type: 'application/pdf');
    if (r.type != ResultType.done) {
      Snack.error(L.tr("PDF ochadigan dastur topilmadi", 'Не найдено приложение для открытия PDF'));
    }
  });
}

/// Tashqi havola (Payme/Click, Telegram bot).
Future<bool> openExternal(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) Snack.error(L.tr("Havolani ochib bo'lmadi", 'Не удалось открыть ссылку'));
  return ok;
}

/// Telefon qilish.
Future<void> callPhone(String? phone) async {
  if (phone == null || phone.isEmpty) return;
  final ok = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
  if (!ok) Snack.error(L.tr("Qo'ng'iroq qilib bo'lmadi", 'Не удалось позвонить'));
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'states.dart';

/// `AsyncValue` → sahifa bolalari: yuklanish (skelet), xato (qayta urinish) yoki ma'lumot.
///
/// Yangilash paytida eski ma'lumot ekranda qoladi (skelet faqat birinchi yuklashda).
List<Widget> asyncChildren<T>(
  AsyncValue<T> value, {
  required List<Widget> Function(T data) data,
  VoidCallback? onRetry,
  SkeletonKind skeleton = SkeletonKind.list,
}) {
  return value.when(
    skipLoadingOnRefresh: true,
    skipLoadingOnReload: true,
    data: data,
    error: (e, _) => [ErrorState(e, onRetry: onRetry)],
    loading: () => [Skeleton(kind: skeleton)],
  );
}

/// Bitta vidjet uchun xuddi shu siyosat.
Widget asyncWidget<T>(
  AsyncValue<T> value, {
  required Widget Function(T data) data,
  VoidCallback? onRetry,
  SkeletonKind skeleton = SkeletonKind.list,
}) {
  return value.when(
    skipLoadingOnRefresh: true,
    skipLoadingOnReload: true,
    data: data,
    error: (e, _) => ErrorState(e, onRetry: onRetry),
    loading: () => Skeleton(kind: skeleton),
  );
}

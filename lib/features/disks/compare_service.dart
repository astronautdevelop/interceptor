import 'package:path/path.dart' as p;
import '../../data/models/scan_project.dart';
import '../../data/services/hash_service.dart';

enum CompareMatchType { exact, possible }

enum CompareDiff { size, caseDiff, extension }

enum HashVerifyStatus { unknown, verified, mismatch }

class CompareFileRef {
  final String projectId;
  final String projectLabel;
  final String name;
  final String path;
  final String extension;
  final int size;
  final String? hash;
  final HashVerifyStatus hashStatus;

  const CompareFileRef({
    required this.projectId,
    required this.projectLabel,
    required this.name,
    required this.path,
    required this.extension,
    required this.size,
    this.hash,
    this.hashStatus = HashVerifyStatus.unknown,
  });

  CompareFileRef withHash(String? h, HashVerifyStatus s) => CompareFileRef(
        projectId: projectId,
        projectLabel: projectLabel,
        name: name,
        path: path,
        extension: extension,
        size: size,
        hash: h,
        hashStatus: s,
      );
}

class CompareGroup {
  final String key;
  final CompareMatchType type;
  final Set<CompareDiff> reasons;
  final List<CompareFileRef> items;

  const CompareGroup({
    required this.key,
    required this.type,
    required this.items,
    this.reasons = const {},
  });

  CompareGroup withItems(List<CompareFileRef> newItems) => CompareGroup(
        key: key,
        type: type,
        reasons: reasons,
        items: newItems,
      );
}

class CompareResult {
  final List<CompareGroup> exact;
  final List<CompareGroup> possible;
  const CompareResult({required this.exact, required this.possible});

  int get totalGroups => exact.length + possible.length;
}

class CompareService {
  static CompareResult compare(List<ScanProject> selected) {
    final all = <CompareFileRef>[];
    for (final project in selected) {
      for (final f in project.files) {
        all.add(CompareFileRef(
          projectId: project.id,
          projectLabel: project.displayName,
          name: f.name,
          path: f.path,
          extension: f.extension,
          size: f.size,
          hash: f.hash,
        ));
      }
    }

    final seen = <String>{};
    final unique = <CompareFileRef>[];
    for (final r in all) {
      if (seen.add(r.path.toLowerCase())) unique.add(r);
    }

    final buckets = <String, List<CompareFileRef>>{};
    for (final r in unique) {
      final baseLower = p.basenameWithoutExtension(r.name).toLowerCase();
      buckets.putIfAbsent(baseLower, () => []).add(r);
    }

    final exact = <CompareGroup>[];
    final possible = <CompareGroup>[];

    buckets.forEach((key, items) {
      if (items.length < 2) return;
      final firstBaseRaw = p.basenameWithoutExtension(items.first.name);
      final firstExtLower = items.first.extension.toLowerCase();
      final firstSize = items.first.size;

      bool allSame = true;
      for (final it in items.skip(1)) {
        final b = p.basenameWithoutExtension(it.name);
        if (b != firstBaseRaw ||
            it.extension.toLowerCase() != firstExtLower ||
            it.size != firstSize) {
          allSame = false;
          break;
        }
      }

      if (allSame) {
        exact.add(CompareGroup(
          key: key,
          type: CompareMatchType.exact,
          items: items,
        ));
      } else {
        final reasons = <CompareDiff>{};
        if (items
                .map((i) => p.basenameWithoutExtension(i.name))
                .toSet()
                .length >
            1) {
          reasons.add(CompareDiff.caseDiff);
        }
        if (items.map((i) => i.extension.toLowerCase()).toSet().length > 1) {
          reasons.add(CompareDiff.extension);
        }
        if (items.map((i) => i.size).toSet().length > 1) {
          reasons.add(CompareDiff.size);
        }
        possible.add(CompareGroup(
          key: key,
          type: CompareMatchType.possible,
          reasons: reasons,
          items: items,
        ));
      }
    });

    int cmp(CompareGroup a, CompareGroup b) => a.items.first.name
        .toLowerCase()
        .compareTo(b.items.first.name.toLowerCase());
    exact.sort(cmp);
    possible.sort(cmp);

    return CompareResult(exact: exact, possible: possible);
  }

  /// Calcola hash (primi 64 KB) per tutti i file di un gruppo e verifica.
  static Future<CompareGroup> verifyGroupHash(CompareGroup group) async {
    final updated = <CompareFileRef>[];
    String? reference;
    for (final item in group.items) {
      final h = await HashService.compute(item.path, limitBytes: 64 * 1024);
      if (h == null) {
        updated.add(item.withHash(null, HashVerifyStatus.unknown));
        continue;
      }
      reference ??= h;
      final status = (h == reference)
          ? HashVerifyStatus.verified
          : HashVerifyStatus.mismatch;
      updated.add(item.withHash(h, status));
    }
    return group.withItems(updated);
  }
}
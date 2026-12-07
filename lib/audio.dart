import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;

import 'main.dart';
import 'prayer_times.dart';
import 'quran_page.dart';

// ---------- القرّاء ----------
// مصدر التلاوات: everyayah.com (ملف لكل آية) — يتيح تتبّع الآية والتكرار.
class Reciter {
  const Reciter(this.name, this.folder);
  final String name;
  final String folder;
}

const kReciters = <Reciter>[
  Reciter('مشاري راشد العفاسي', 'Alafasy_128kbps'),
  Reciter('عبد الباسط عبد الصمد (مرتّل)', 'Abdul_Basit_Murattal_192kbps'),
  Reciter('محمود خليل الحصري', 'Husary_128kbps'),
  Reciter('محمد صديق المنشاوي (مرتّل)', 'Minshawy_Murattal_128kbps'),
  Reciter('عبد الرحمن السديس', 'Abdurrahmaan_As-Sudais_192kbps'),
  Reciter('سعود الشريم', 'Saood_ash-Shuraym_128kbps'),
  Reciter('ماهر المعيقلي', 'MaherAlMuaiqly128kbps'),
  Reciter('سعد الغامدي', 'Ghamadi_40kbps'),
  Reciter('علي الحذيفي', 'Hudhaify_128kbps'),
  Reciter('أبو بكر الشاطري', 'Abu_Bakr_Ash-Shaatree_128kbps'),
  Reciter('ناصر القطامي', 'Nasser_Alqatami_128kbps'),
  Reciter('أحمد بن علي العجمي', 'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net'),
];

int get reciterIdx => (prefs.getInt('reciter') ?? 0).clamp(0, kReciters.length - 1);
Reciter get currentReciter => kReciters[reciterIdx];

String _pad(int n, int w) => n.toString().padLeft(w, '0');
String ayahFileName(int s, int a) => '${_pad(s, 3)}${_pad(a, 3)}.mp3';
String ayahUrl(Reciter r, int s, int a) => 'https://everyayah.com/data/${r.folder}/${ayahFileName(s, a)}';

// ---------- المشغّل ----------
class QuranAudio {
  QuranAudio._();
  static final QuranAudio I = QuranAudio._();

  late final AudioPlayer player = AudioPlayer();

  /// (سورة، آية) الجاري تشغيلها. الآية 0 = البسملة. null = لا يوجد تشغيل.
  final ValueNotifier<(int, int)?> current = ValueNotifier<(int, int)?>(null);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);
  final ValueNotifier<DateTime?> sleepAt = ValueNotifier<DateTime?>(null);

  /// (سورة، نسبة التقدّم) أثناء التحميل.
  final ValueNotifier<(int, double)?> download = ValueNotifier<(int, double)?>(null);
  final ValueNotifier<int> filesTick = ValueNotifier<int>(0);

  List<(int, int)> _queue = const [];
  Directory? _root;
  Timer? _sleep;
  bool _cancelDownload = false;
  bool _inited = false;

  Future<void> init() async {
    if (_inited) return;
    _inited = true;
    try {
      final docs = await getApplicationDocumentsDirectory();
      _root = Directory('${docs.path}/audio');
    } catch (_) {}
    player.currentIndexStream.listen((i) {
      if (i == null || i < 0 || i >= _queue.length) return;
      current.value = _queue[i];
    });
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed) {
        current.value = null;
        unawaited(player.stop());
      }
    });
    player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
      error.value = 'تعذّر تشغيل التلاوة. تحقق من الاتصال بالإنترنت أو حمّل السورة أولًا.';
    });
  }

  // ----- الإعدادات -----
  int get repeatEach => (prefs.getInt('au_rep') ?? 1).clamp(1, 10);
  double get speed => prefs.getDouble('au_speed') ?? 1.0;
  bool get loopSurah => prefs.getBool('au_loop') ?? false;

  // ----- الملفات المحلية -----
  File? _file(Reciter r, int s, int a) {
    final root = _root;
    if (root == null) return null;
    return File('${root.path}/${r.folder}/${ayahFileName(s, a)}');
  }

  bool _hasLocal(Reciter r, int s, int a) {
    final f = _file(r, s, a);
    return f != null && f.existsSync() && f.lengthSync() > 1000;
  }

  bool isDownloaded(int surah) {
    final r = currentReciter;
    for (var a = 1; a <= quran.getVerseCount(surah); a++) {
      if (!_hasLocal(r, surah, a)) return false;
    }
    return true;
  }

  // ----- التشغيل -----
  Future<void> play(int surah, {int from = 1}) async {
    error.value = null;
    final r = currentReciter;
    final count = quran.getVerseCount(surah);
    final rep = repeatEach;
    final surahName = quran.getSurahNameArabic(surah);
    final entries = <(int, int)>[];
    final sources = <AudioSource>[];

    void add(int fileSurah, int fileAyah, int shownAyah, String title) {
      final tag = MediaItem(
        id: '${r.folder}/${ayahFileName(fileSurah, fileAyah)}#${sources.length}',
        album: 'سورة $surahName',
        title: title,
        artist: r.name,
      );
      final local = _file(r, fileSurah, fileAyah);
      final Uri uri = (local != null && _hasLocal(r, fileSurah, fileAyah))
          ? Uri.file(local.path)
          : Uri.parse(ayahUrl(r, fileSurah, fileAyah));
      sources.add(AudioSource.uri(uri, tag: tag));
      entries.add((surah, shownAyah));
    }

    if (from <= 1 && surah != 1 && surah != 9) add(1, 1, 0, 'البسملة');
    for (var a = from.clamp(1, count); a <= count; a++) {
      for (var k = 0; k < rep; k++) {
        add(surah, a, a, 'سورة $surahName - الآية ${arabicNumber(a)}');
      }
    }

    _queue = entries;
    try {
      // ignore: deprecated_member_use
      final playlist = ConcatenatingAudioSource(children: sources, useLazyPreparation: true);
      await player.setAudioSource(playlist, initialIndex: 0);
      await player.setSpeed(speed);
      await player.setLoopMode(loopSurah ? LoopMode.all : LoopMode.off);
      current.value = entries.first;
      unawaited(player.play());
    } catch (e) {
      error.value = 'تعذّر تشغيل التلاوة. تحقق من الاتصال بالإنترنت أو حمّل السورة أولًا.';
    }
  }

  Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      unawaited(player.play());
    }
  }

  Future<void> next() => player.seekToNext();
  Future<void> previous() => player.seekToPrevious();

  Future<void> stop() async {
    _sleep?.cancel();
    sleepAt.value = null;
    current.value = null;
    await player.stop();
  }

  Future<void> restartHere() async {
    final c = current.value;
    if (c == null) return;
    await play(c.$1, from: c.$2 < 1 ? 1 : c.$2);
  }

  Future<void> setSpeed(double v) async {
    await prefs.setDouble('au_speed', v);
    await player.setSpeed(v);
  }

  Future<void> setLoop(bool v) async {
    await prefs.setBool('au_loop', v);
    await player.setLoopMode(v ? LoopMode.all : LoopMode.off);
  }

  void setSleep(Duration? d) {
    _sleep?.cancel();
    sleepAt.value = null;
    if (d == null) return;
    sleepAt.value = DateTime.now().add(d);
    _sleep = Timer(d, () {
      unawaited(player.pause());
      sleepAt.value = null;
    });
  }

  // ----- التحميل للاستماع دون إنترنت -----
  void cancelDownload() => _cancelDownload = true;

  Future<bool> downloadSurah(int surah) async {
    final root = _root;
    if (root == null) {
      error.value = 'التخزين المحلي غير متاح على هذا الجهاز.';
      return false;
    }
    final r = currentReciter;
    final count = quran.getVerseCount(surah);
    final todo = <(int, int)>[
      if (surah != 1 && surah != 9) (1, 1),
      for (var a = 1; a <= count; a++) (surah, a),
    ].where((e) => !_hasLocal(r, e.$1, e.$2)).toList();

    _cancelDownload = false;
    var done = 0;
    download.value = (surah, 0.0);
    final dir = Directory('${root.path}/${r.folder}');
    final client = http.Client();
    try {
      await dir.create(recursive: true);
      for (var i = 0; i < todo.length; i += 4) {
        if (_cancelDownload) break;
        final batch = todo.skip(i).take(4).toList();
        await Future.wait(batch.map((e) async {
          final res = await client
              .get(Uri.parse(ayahUrl(r, e.$1, e.$2)))
              .timeout(const Duration(seconds: 30));
          if (res.statusCode != 200 || res.bodyBytes.length < 1000) {
            throw HttpException('HTTP ${res.statusCode}');
          }
          final f = File('${dir.path}/${ayahFileName(e.$1, e.$2)}');
          final tmp = File('${f.path}.part');
          await tmp.writeAsBytes(res.bodyBytes, flush: true);
          await tmp.rename(f.path);
          done++;
          download.value = (surah, done / todo.length);
        }));
      }
      return !_cancelDownload;
    } catch (_) {
      error.value = 'تعذّر تحميل السورة. تحقق من الاتصال وأعد المحاولة.';
      return false;
    } finally {
      client.close();
      download.value = null;
      filesTick.value++;
    }
  }

  Future<void> deleteSurah(int surah) async {
    final r = currentReciter;
    for (var a = 1; a <= quran.getVerseCount(surah); a++) {
      try {
        final f = _file(r, surah, a);
        if (f != null && f.existsSync()) await f.delete();
      } catch (_) {}
    }
    filesTick.value++;
  }
}

// ---------- واجهات ----------
Future<void> pickReciter(BuildContext context) async {
  final chosen = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(sheet).height * .7,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('اختر القارئ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: kReciters.length,
                itemBuilder: (_, i) => ListTile(
                  leading: Icon(Icons.record_voice_over, color: i == reciterIdx ? kGold : null),
                  title: Text(kReciters[i].name),
                  trailing: i == reciterIdx ? const Icon(Icons.check_circle, color: kGreen) : null,
                  onTap: () => Navigator.pop(sheet, i),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (chosen != null && chosen != reciterIdx) {
    await prefs.setInt('reciter', chosen);
    final au = QuranAudio.I;
    if (au.current.value != null) await au.restartHere();
  }
}

Future<void> showAudioOptions(BuildContext context, int surah) {
  final au = QuranAudio.I;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheetCtx, setSheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ListenableBuilder(
            listenable: Listenable.merge([au.download, au.sleepAt, au.filesTick]),
            builder: (_, __) {
              final dl = au.download.value;
              final double? progress = (dl != null && dl.$1 == surah) ? dl.$2 : null;
              final downloaded = progress == null && au.isDownloaded(surah);
              final sleepAt = au.sleepAt.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('خيارات التلاوة',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.record_voice_over),
                    title: const Text('القارئ'),
                    subtitle: Text(currentReciter.name),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () async {
                      await pickReciter(sheetCtx);
                      setSheet(() {});
                    },
                  ),
                  const Text('تكرار كل آية', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  SegmentedButton<int>(
                    segments: [
                      for (final n in const [1, 2, 3, 5, 10])
                        ButtonSegment(value: n, label: Text(arabicNumber(n))),
                    ],
                    selected: {const [1, 2, 3, 5, 10].contains(au.repeatEach) ? au.repeatEach : 1},
                    onSelectionChanged: (v) async {
                      await prefs.setInt('au_rep', v.first);
                      setSheet(() {});
                      if (au.current.value != null) await au.restartHere();
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text('سرعة التلاوة', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 0.75, label: Text('٠٫٧٥×')),
                      ButtonSegment(value: 1.0, label: Text('١×')),
                      ButtonSegment(value: 1.25, label: Text('١٫٢٥×')),
                      ButtonSegment(value: 1.5, label: Text('١٫٥×')),
                    ],
                    selected: {const [0.75, 1.0, 1.25, 1.5].contains(au.speed) ? au.speed : 1.0},
                    onSelectionChanged: (v) async {
                      await au.setSpeed(v.first);
                      setSheet(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إعادة السورة بعد انتهائها'),
                    value: au.loopSurah,
                    onChanged: (v) async {
                      await au.setLoop(v);
                      setSheet(() {});
                    },
                  ),
                  const Text('مؤقّت النوم', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('إيقاف'),
                        selected: sleepAt == null,
                        onSelected: (_) => au.setSleep(null),
                      ),
                      for (final m in const [15, 30, 60])
                        ChoiceChip(
                          label: Text('${arabicNumber(m)} د'),
                          selected: false,
                          onSelected: (_) => au.setSleep(Duration(minutes: m)),
                        ),
                    ],
                  ),
                  if (sleepAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('سيتوقف التشغيل عند ${formatTimeAr(sleepAt)}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                  const Divider(height: 24),
                  if (progress != null) ...[
                    Text('جارٍ تحميل السورة... ${arabicNumber((progress * 100).round())}٪'),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: progress),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(onPressed: au.cancelDownload, child: const Text('إلغاء')),
                    ),
                  ] else if (downloaded)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.download_done, color: kGreen),
                      title: const Text('السورة محمّلة للاستماع دون إنترنت'),
                      subtitle: const Text('اضغط لحذف الملفات الصوتية'),
                      onTap: () => au.deleteSurah(surah),
                    )
                  else
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.download),
                      title: const Text('تحميل السورة للاستماع دون إنترنت'),
                      subtitle: Text('بصوت ${currentReciter.name}'),
                      onTap: () async {
                        final ok = await au.downloadSurah(surah);
                        if (ok && context.mounted) toast(context, 'تم تحميل السورة');
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// شريط التحكم أسفل شاشة القراءة (يظهر عند تشغيل تلاوة هذه السورة).
class AudioBar extends StatelessWidget {
  const AudioBar({super.key, required this.surah});
  final int surah;

  @override
  Widget build(BuildContext context) {
    final au = QuranAudio.I;
    return ValueListenableBuilder<(int, int)?>(
      valueListenable: au.current,
      builder: (context, cur, _) {
        if (cur == null || cur.$1 != surah) return const SizedBox.shrink();
        final label = cur.$2 == 0 ? 'البسملة' : 'الآية ${arabicNumber(cur.$2)}';
        return Material(
          color: kDeep,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          color: Colors.white,
                          tooltip: 'السابق',
                          icon: const Icon(Icons.skip_previous),
                          onPressed: au.previous,
                        ),
                        const _PlayPauseButton(),
                        IconButton(
                          color: Colors.white,
                          tooltip: 'التالي',
                          icon: const Icon(Icons.skip_next),
                          onPressed: au.next,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label,
                            style: const TextStyle(color: kGold, fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(currentReciter.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    color: Colors.white,
                    tooltip: 'خيارات التلاوة',
                    icon: const Icon(Icons.tune),
                    onPressed: () => showAudioOptions(context, surah),
                  ),
                  IconButton(
                    color: Colors.white,
                    tooltip: 'إيقاف',
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: au.stop,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton();

  @override
  Widget build(BuildContext context) {
    final p = QuranAudio.I.player;
    return StreamBuilder<PlayerState>(
      stream: p.playerStateStream,
      initialData: p.playerState,
      builder: (_, snap) {
        final st = snap.data;
        final loading = st != null &&
            st.playing &&
            (st.processingState == ProcessingState.loading || st.processingState == ProcessingState.buffering);
        if (loading) {
          return const SizedBox(
            width: 48,
            height: 48,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 2.5, color: kGold),
            ),
          );
        }
        final playing = st?.playing ?? false;
        return IconButton(
          color: kGold,
          iconSize: 36,
          tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
          icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_filled),
          onPressed: QuranAudio.I.toggle,
        );
      },
    );
  }
}

/// مشغّل مصغّر يظهر في الشاشة الرئيسية أثناء التلاوة.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final au = QuranAudio.I;
    return ValueListenableBuilder<(int, int)?>(
      valueListenable: au.current,
      builder: (context, cur, _) {
        if (cur == null) return const SizedBox.shrink();
        final label = cur.$2 == 0 ? 'البسملة' : 'الآية ${arabicNumber(cur.$2)}';
        return Material(
          color: kDeep,
          child: InkWell(
            onTap: () => openSurah(context, cur.$1, cur.$2 < 1 ? 1 : cur.$2),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq, color: kGold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'سورة ${quran.getSurahNameArabic(cur.$1)} • $label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Directionality(textDirection: TextDirection.ltr, child: _PlayPauseButton()),
                  IconButton(
                    color: Colors.white70,
                    tooltip: 'إيقاف',
                    icon: const Icon(Icons.close),
                    onPressed: au.stop,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

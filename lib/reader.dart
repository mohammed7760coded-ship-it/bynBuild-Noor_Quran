import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'audio.dart';
import 'main.dart';
import 'quran_page.dart';

const _chunk = 6; // عدد الآيات في كل كتلة نص متصلة

class _ReadTheme {
  const _ReadTheme(this.name, this.outer, this.paper, this.text);
  final String name;
  final Color outer, paper, text;
}

const _themes = <_ReadTheme>[
  _ReadTheme('ورقي', Color(0xFFE6DBBC), Color(0xFFFBF4DF), Color(0xFF1A1A1A)),
  _ReadTheme('نعناعي', Color(0xFFC9DEDB), Color(0xFFE0F2F1), Color(0xFF101010)),
  _ReadTheme('أبيض', Color(0xFFE4E4E4), Color(0xFFFFFFFF), Color(0xFF101010)),
  _ReadTheme('ليلي', Color(0xFF0A0F0E), Color(0xFF15201D), Color(0xFFEDE3C2)),
  _ReadTheme('أسود', Color(0xFF000000), Color(0xFF000000), Color(0xFFE9DFBF)),
];

class SurahPage extends StatefulWidget {
  const SurahPage({super.key, required this.surah, this.startAyah = 1});
  final int surah;
  final int startAyah;

  @override
  State<SurahPage> createState() => _SurahPageState();
}

class _SurahPageState extends State<SurahPage> {
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  final _recs = <int, TapGestureRecognizer>{};
  Timer? _timer;
  Timer? _autoTimer;
  bool _armed = false;
  int? _focus;
  int? _selected;

  // وضع الحفظ والمراجعة
  bool _hifzMode = false;
  final Set<int> _revealed = <int>{};

  // التمرير التلقائي
  bool _autoScroll = false;
  int _autoSpeed = 1; // 0: بطيء، 1: متوسط، 2: سريع
  int _currentChunk = 0;

  double _font = prefs.getDouble('fontSize') ?? 30;
  double _line = prefs.getDouble('lineH') ?? 2.1;
  int _theme = (prefs.getInt('readTheme') ?? 0).clamp(0, _themes.length - 1);
  bool _wake = prefs.getBool('wake') ?? false;
  bool _showTranslation = prefs.getBool('showTr') ?? false;

  late final int _count = quran.getVerseCount(widget.surah);
  int get _chunks => (_count + _chunk - 1) ~/ _chunk;
  _ReadTheme get _t => _themes[_theme];

  @override
  void initState() {
    super.initState();
    _focus = widget.startAyah > 1 ? widget.startAyah : null;
    _positions.itemPositions.addListener(_onPositions);
    Future<void>.delayed(const Duration(milliseconds: 1500), () => _armed = true);
    if (_wake) _setWake(true);
    QuranAudio.I.current.addListener(_onAudio);
    QuranAudio.I.error.addListener(_onAudioError);
  }

  // ---- التلاوة الصوتية ----
  int? _playChunk;

  void _onAudio() {
    if (!mounted) return;
    final c = QuranAudio.I.current.value;
    if (c != null && c.$1 == widget.surah && c.$2 >= 1) {
      final chunkIdx = 1 + (c.$2 - 1) ~/ _chunk;
      final prev = _playChunk;
      _playChunk = chunkIdx;
      if (prev != chunkIdx && _scroll.isAttached) {
        _scroll.scrollTo(index: chunkIdx, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      }
    } else {
      _playChunk = null;
    }
    setState(() {});
  }

  void _onAudioError() {
    final e = QuranAudio.I.error.value;
    if (e != null && mounted) toast(context, e);
  }

  int get _visibleAyah {
    final idx = _currentChunk;
    return idx <= 0 ? 1 : min((idx - 1) * _chunk + 1, _count);
  }

  Future<void> _toggleAudio() async {
    final au = QuranAudio.I;
    final c = au.current.value;
    if (c != null && c.$1 == widget.surah) {
      await au.toggle();
      return;
    }
    haptic();
    await au.play(widget.surah, from: _visibleAyah);
  }

  @override
  void dispose() {
    QuranAudio.I.current.removeListener(_onAudio);
    QuranAudio.I.error.removeListener(_onAudioError);
    _timer?.cancel();
    _autoTimer?.cancel();
    _positions.itemPositions.removeListener(_onPositions);
    for (final r in _recs.values) {
      r.dispose();
    }
    _setWake(false);
    super.dispose();
  }

  Future<void> _setWake(bool v) async {
    try {
      await WakelockPlus.toggle(enable: v);
    } catch (_) {}
  }

  void _onPositions() {
    final vis = _positions.itemPositions.value.where((p) => p.itemTrailingEdge > 0.05);
    if (vis.isNotEmpty) {
      _currentChunk = vis.map((p) => p.index).reduce(min);
    }
    if (!_armed) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 700), _save);
  }

  void _toggleAutoScroll() {
    if (_autoScroll) {
      _autoTimer?.cancel();
      setState(() => _autoScroll = false);
      return;
    }
    setState(() => _autoScroll = true);
    _scheduleNextAutoStep();
  }

  void _scheduleNextAutoStep() {
    _autoTimer?.cancel();
    if (!_autoScroll || !mounted) return;
    final secs = _autoSpeed == 0 ? 11 : (_autoSpeed == 1 ? 7 : 4);
    _autoTimer = Timer(Duration(seconds: secs), () {
      if (!mounted || !_autoScroll) return;
      final next = _currentChunk + 1;
      if (next > _chunks) {
        setState(() => _autoScroll = false);
        return;
      }
      _scroll.scrollTo(
        index: next,
        duration: Duration(milliseconds: secs * 450),
        curve: Curves.easeInOut,
      );
      _currentChunk = next;
      _scheduleNextAutoStep();
    });
  }

  // حفظ موضع القراءة تلقائيًا
  void _save() {
    final vis = _positions.itemPositions.value.where((p) => p.itemTrailingEdge > 0.05);
    if (vis.isEmpty) return;
    final idx = vis.map((p) => p.index).reduce(min);
    final ayah = idx <= 0 ? 1 : min((idx - 1) * _chunk + 1, _count);
    prefs.setInt('lastSurah', widget.surah);
    prefs.setInt('lastAyah', ayah);
  }

  TapGestureRecognizer _rec(int n) =>
      _recs.putIfAbsent(n, () => TapGestureRecognizer()..onTap = () => _tapAyah(n));

  void _tapAyah(int n) {
    if (_hifzMode) {
      haptic();
      setState(() {
        if (_revealed.contains(n)) {
          _revealed.remove(n);
        } else {
          _revealed.add(n);
        }
      });
      return;
    }
    setState(() => _selected = n);
    showAyahActions(context, widget.surah, n, () {
      if (mounted) setState(() {});
    }).whenComplete(() {
      if (mounted) setState(() => _selected = null);
    });
  }

  void _goSurah(int s) =>
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SurahPage(surah: s)));

  void _jumpToAyah(int a) {
    setState(() => _focus = a);
    _scroll.jumpTo(index: 1 + (a - 1) ~/ _chunk);
  }

  Future<void> _askAyah() async {
    final c = TextEditingController();
    final a = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('اذهب إلى آية (١ - ${arabicNumber(_count)})'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'رقم الآية'),
          onSubmitted: (v) => Navigator.pop(d, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text)), child: const Text('اذهب')),
        ],
      ),
    );
    c.dispose();
    if (a != null && a >= 1 && a <= _count) _jumpToAyah(a);
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (_, setSheet) {
          void both(VoidCallback f) {
            setState(f);
            setSheet(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.headphones),
                    title: const Text('التلاوة الصوتية: القارئ والتكرار والتحميل'),
                    subtitle: Text(currentReciter.name),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () async {
                      Navigator.pop(sheet);
                      await showAudioOptions(context, widget.surah);
                    },
                  ),
                  const Divider(),
                  const Text('خلفية القراءة', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < _themes.length; i++)
                        ChoiceChip(
                          avatar: CircleAvatar(backgroundColor: _themes[i].paper, radius: 9),
                          label: Text(_themes[i].name),
                          selected: _theme == i,
                          onSelected: (_) => both(() {
                            _theme = i;
                            prefs.setInt('readTheme', i);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('حجم الخط: ${arabicNumber(_font.round())}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Slider(
                    value: _font,
                    min: 20,
                    max: 48,
                    divisions: 14,
                    onChanged: (v) => both(() => _font = v),
                    onChangeEnd: (v) => prefs.setDouble('fontSize', v),
                  ),
                  const Text('تباعد الأسطر', style: TextStyle(fontWeight: FontWeight.bold)),
                  Slider(
                    value: _line,
                    min: 1.6,
                    max: 2.8,
                    onChanged: (v) => both(() => _line = v),
                    onChangeEnd: (v) => prefs.setDouble('lineH', v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('عرض الترجمة الإنجليزية أسفل الآيات'),
                    value: _showTranslation,
                    onChanged: (v) {
                      both(() => _showTranslation = v);
                      prefs.setBool('showTr', v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إبقاء الشاشة مضاءة أثناء القراءة'),
                    value: _wake,
                    onChanged: (v) {
                      both(() => _wake = v);
                      prefs.setBool('wake', v);
                      _setWake(v);
                    },
                  ),
                  const Divider(),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('سرعة التمرير التلقائي', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('بطيء')),
                          ButtonSegment(value: 1, label: Text('متوسط')),
                          ButtonSegment(value: 2, label: Text('سريع')),
                        ],
                        selected: {_autoSpeed},
                        onSelectionChanged: (v) => both(() {
                          _autoSpeed = v.first;
                          if (_autoScroll) _scheduleNextAutoStep();
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _paper(Widget child, {EdgeInsets padding = EdgeInsets.zero}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: padding,
        color: _t.paper,
        child: child,
      );

  Widget _banner() {
    final s = widget.surah;
    final makki = quran.getPlaceOfRevelation(s).toLowerCase().startsWith('mak');
    final startPage = quran.getPageNumber(s, 1);
    return _paper(
      Column(
        children: [
          Container(
            height: 94,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGreen, kDeep]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kGold, width: 2),
            ),
            child: Container(
              margin: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: kGold.withValues(alpha: .5)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 58, child: CustomPaint(painter: _OrnamentPainter())),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          child: Text('سورة ${quran.getSurahNameArabic(s)}',
                              style: const TextStyle(
                                  fontFamily: kQuranFont, color: kGold, fontSize: 30, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(
                            '${makki ? 'مكية' : 'مدنية'} • آياتها ${arabicNumber(_count)} • الجزء ${arabicNumber(juzOf(s, 1))} • ص ${arabicNumber(startPage)}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 58, child: CustomPaint(painter: _OrnamentPainter())),
                ],
              ),
            ),
          ),
          if (s != 1 && s != 9)
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4),
              child: Text(quran.basmala,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: kQuranFont, fontSize: _font, height: _line, color: _t.text)),
            ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    );
  }

  Widget _marker(int n) {
    final bm = isBookmarked(widget.surah, n);
    final noted = hasAyahNote(widget.surah, n);
    final sajdah = quran.isSajdahVerse(widget.surah, n);
    final d = _font * .95;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sajdah)
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text('۩', style: TextStyle(fontSize: _font * .85, color: kGold, fontWeight: FontWeight.bold)),
          ),
        Container(
          width: d,
          height: d,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bm ? kGold : (noted ? kGreen.withValues(alpha: .22) : null),
            border: Border.all(color: noted ? kGreen : kGold, width: 1.6),
          ),
          child: Text(
            arabicNumber(n),
            style: TextStyle(
              fontSize: d * (n > 99 ? .34 : .42),
              height: 1,
              fontWeight: FontWeight.bold,
              color: bm ? Colors.black : _t.text,
            ),
          ),
        ),
      ],
    );
  }

  Color? _bg(int n) {
    if (_hifzMode && !_revealed.contains(n)) {
      return _t.text.withValues(alpha: .12);
    }
    final pc = QuranAudio.I.current.value;
    if (pc != null && pc.$1 == widget.surah && pc.$2 == n) return kGold.withValues(alpha: .55);
    if (_selected == n) return kGold.withValues(alpha: .42);
    if (_focus == n) return kGold.withValues(alpha: .28);
    final hl = getAyahHighlight(widget.surah, n);
    if (hl != null && hl >= 0 && hl < kHighlightColors.length) {
      return kHighlightColors[hl];
    }
    if (prefs.getInt('lastSurah') == widget.surah && prefs.getInt('lastAyah') == n) {
      return kGreen.withValues(alpha: .20);
    }
    return null;
  }

  Widget _chunkItem(int ci) {
    final s = widget.surah;
    final from = ci * _chunk + 1;
    final to = min(from + _chunk - 1, _count);
    final firstPage = quran.getPageNumber(s, from);
    final prevPage = from > 1 ? quran.getPageNumber(s, from - 1) : firstPage;
    final showPageHeader = ci == 0 || firstPage != prevPage;

    if (_showTranslation && !_hifzMode) {
      return _paper(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showPageHeader) _pageDivider(firstPage, juzOf(s, from)),
            for (var n = from; n <= to; n++)
              InkWell(
                onTap: () => _tapAyah(n),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(
                    color: _bg(n),
                    border: Border(bottom: BorderSide(color: kGold.withValues(alpha: .25))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: cleanVerse(s, n)),
                          WidgetSpan(alignment: PlaceholderAlignment.middle, child: _marker(n)),
                        ]),
                        textAlign: TextAlign.right,
                        style: TextStyle(fontFamily: kQuranFont, fontSize: _font, height: _line, color: _t.text),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        quran.getVerseTranslation(s, n),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 14, height: 1.5, color: _t.text.withValues(alpha: .78)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      );
    }

    final spans = <InlineSpan>[
      for (var n = from; n <= to; n++) ...[
        TextSpan(
          text: cleanVerse(s, n),
          recognizer: _rec(n),
          style: TextStyle(
            backgroundColor: _bg(n),
            color: (_hifzMode && !_revealed.contains(n)) ? Colors.transparent : _t.text,
          ),
        ),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(onTap: () => _tapAyah(n), child: _marker(n)),
        ),
        const TextSpan(text: ' '),
      ],
    ];
    return _paper(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showPageHeader && ci > 0) _pageDivider(firstPage, juzOf(s, from)),
          Text.rich(
            TextSpan(children: spans),
            textAlign: TextAlign.justify,
            style: TextStyle(fontFamily: kQuranFont, fontSize: _font, height: _line, color: _t.text),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    );
  }

  Widget _pageDivider(int page, int juz) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: Divider(color: kGold.withValues(alpha: .5))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: kGold.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kGold.withValues(alpha: .5)),
              ),
              child: Text(
                'صفحة ${arabicNumber(page)} • الجزء ${arabicNumber(juz)}',
                style: TextStyle(fontSize: 11, color: _t.text.withValues(alpha: .8), fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(child: Divider(color: kGold.withValues(alpha: .5))),
          ],
        ),
      );

  Widget _footer() {
    final s = widget.surah;
    return Column(
      children: [
        _paper(const SizedBox(height: 10)),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (s > 1)
                FilledButton.tonalIcon(
                  onPressed: () => _goSurah(s - 1),
                  icon: const Icon(Icons.chevron_right),
                  label: Text(quran.getSurahNameArabic(s - 1)),
                )
              else
                const SizedBox(),
              if (s < quran.totalSurahCount)
                FilledButton.tonalIcon(
                  onPressed: () => _goSurah(s + 1),
                  icon: const Icon(Icons.chevron_left),
                  label: Text(quran.getSurahNameArabic(s + 1)),
                )
              else
                const SizedBox(),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final startIndex = widget.startAyah > 1 ? 1 + (widget.startAyah.clamp(1, _count) - 1) ~/ _chunk : 0;
    return Scaffold(
      backgroundColor: _t.outer,
      appBar: AppBar(
        title: Text('سورة ${quran.getSurahNameArabic(widget.surah)}'),
        actions: [
          ValueListenableBuilder<(int, int)?>(
            valueListenable: QuranAudio.I.current,
            builder: (_, cur, __) {
              final mine = cur != null && cur.$1 == widget.surah;
              return IconButton(
                tooltip: mine ? 'تشغيل / إيقاف التلاوة' : 'استماع للسورة',
                icon: Icon(mine ? Icons.headphones : Icons.headphones_outlined, color: mine ? kGold : null),
                onPressed: _toggleAudio,
              );
            },
          ),
          IconButton(
            tooltip: _hifzMode ? 'إنهاء وضع الحفظ' : 'وضع الحفظ والمراجعة',
            icon: Icon(_hifzMode ? Icons.visibility : Icons.visibility_off_outlined,
                color: _hifzMode ? kGold : null),
            onPressed: () {
              haptic();
              setState(() {
                _hifzMode = !_hifzMode;
                _revealed.clear();
              });
              toast(context, _hifzMode ? 'وضع الحفظ مفعّل: اضغط على أي آية لإظهارها أو إخفائها' : 'تم العودة لوضع القراءة');
            },
          ),
          IconButton(
            tooltip: _autoScroll ? 'إيقاف التمرير التلقائي' : 'تمرير تلقائي',
            icon: Icon(_autoScroll ? Icons.pause_circle_filled : Icons.play_circle_outline,
                color: _autoScroll ? kGold : null),
            onPressed: _toggleAutoScroll,
          ),
          IconButton(tooltip: 'اذهب إلى آية', icon: const Icon(Icons.pin_drop_outlined), onPressed: _askAyah),
          IconButton(tooltip: 'إعدادات القراءة', icon: const Icon(Icons.tune), onPressed: _openSettings),
        ],
      ),
      body: Centered(
        child: Column(
          children: [
            if (_hifzMode)
              Container(
                color: kDeep,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.psychology, color: kGold, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'وضع الحفظ (${arabicNumber(_revealed.length)} / ${arabicNumber(_count)})',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        if (_revealed.length == _count) {
                          _revealed.clear();
                        } else {
                          _revealed.addAll([for (var i = 1; i <= _count; i++) i]);
                        }
                      }),
                      child: Text(
                        _revealed.length == _count ? 'إخفاء الكل' : 'كشف الكل',
                        style: const TextStyle(color: kGold),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ScrollablePositionedList.builder(
                itemScrollController: _scroll,
                itemPositionsListener: _positions,
                initialScrollIndex: startIndex,
                itemCount: _chunks + 2,
                itemBuilder: (_, i) {
                  if (i == 0) return _banner();
                  if (i == _chunks + 1) return _footer();
                  return _chunkItem(i - 1);
                },
              ),
            ),
            AudioBar(surah: widget.surah),
          ],
        ),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  const _OrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = min(size.width, size.height) * .38;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8;
      final p = c + Offset(cos(a), sin(a)) * (i.isEven ? r : r * .7);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = kGold.withValues(alpha: .18));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = kGold,
    );
    canvas.drawCircle(c, r * .28, Paint()..color = kGold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import 'main.dart';
import 'names.dart';
import 'quran_page.dart';

typedef Zikr = (String text, int count);

String _verses(int surah, int from, int to) =>
    [for (var i = from; i <= to; i++) cleanVerse(surah, i)].join(' ۝ ');

String _surah(int s) => '${quran.basmala}\n${_verses(s, 1, quran.getVerseCount(s))}';

final _kursi = _verses(2, 255, 255);
final _baqarahEnd = _verses(2, 285, 286);

List<Zikr> _threeQuls(int count) => [(_surah(112), count), (_surah(113), count), (_surah(114), count)];

const _sayyid =
    'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ';
const _bism =
    'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ';
const _radeet = 'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا';
const _subhan = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';

final Map<String, (IconData, List<Zikr>)> _sections = {
  'أذكار الصباح': (
    Icons.wb_sunny,
    [
      (_kursi, 1),
      ..._threeQuls(3),
      ('أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 1),
      ('اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ', 1),
      (_sayyid, 1),
      (_bism, 3),
      (_radeet, 3),
      ('يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ', 1),
      (_subhan, 100),
    ]
  ),
  'أذكار المساء': (
    Icons.nights_stay,
    [
      (_kursi, 1),
      ..._threeQuls(3),
      ('أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 1),
      ('اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ', 1),
      (_sayyid, 1),
      (_bism, 3),
      (_radeet, 3),
      ('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ', 3),
      (_subhan, 100),
    ]
  ),
  'أذكار بعد الصلاة': (
    Icons.mosque,
    [
      ('أَسْتَغْفِرُ اللَّهَ', 3),
      ('اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ', 1),
      ('سُبْحَانَ اللَّهِ', 33),
      ('الْحَمْدُ لِلَّهِ', 33),
      ('اللَّهُ أَكْبَرُ', 33),
      ('لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 1),
      (_kursi, 1),
    ]
  ),
  'أذكار النوم': (
    Icons.bedtime,
    [
      (_kursi, 1),
      (_baqarahEnd, 1),
      ..._threeQuls(3),
      ('بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا', 1),
      ('اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ', 3),
      ('سُبْحَانَ اللَّهِ', 33),
      ('الْحَمْدُ لِلَّهِ', 33),
      ('اللَّهُ أَكْبَرُ', 34),
    ]
  ),
  'أدعية قرآنية جامعة': (
    Icons.auto_awesome,
    [
      ('رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', 1),
      ('رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِن لَّدُنكَ رَحْمَةً إِنَّكَ أَنتَ الْوَهَّابُ', 1),
      ('رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا', 1),
      ('رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي وَاحْلُلْ عُقْدَةً مِّن لِّسَانِي يَفْقَهُوا قَوْلِي', 1),
      ('لَا إِلَهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ', 3),
      ('رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ', 1),
      ('رَبِّ زِدْنِي عِلْمًا', 3),
    ]
  ),
  'الرقية الشرعية': (
    Icons.shield_outlined,
    [
      (_verses(1, 1, 7), 1),
      (_kursi, 1),
      (_baqarahEnd, 1),
      ..._threeQuls(3),
      ('أَذْهِبِ الْبَاسَ رَبَّ النَّاسِ، اشْفِ وَأَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا', 3),
      ('بِسْمِ اللَّهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللَّهُ يَشْفِيكَ، بِسْمِ اللَّهِ أَرْقِيكَ', 3),
      ('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ، مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لَامَّةٍ', 3),
    ]
  ),
  'أذكار الاستيقاظ': (
    Icons.alarm,
    [
      ('الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ', 1),
      ('الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي، وَرَدَّ عَلَيَّ رُوحِي، وَأَذِنَ لِي بِذِكْرِهِ', 1),
      ('لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ، رَبِّ اغْفِرْ لِي', 1),
    ]
  ),
};

class AzkarPage extends StatelessWidget {
  const AzkarPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الأذكار والأدعية')),
        body: Centered(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(Icons.stars, size: 34, color: Theme.of(context).colorScheme.primary),
                  title: const Text('أسماء الله الحسنى', style: TextStyle(fontSize: 20)),
                  subtitle: const Text('٩٩ اسمًا مع معانيها'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NamesPage())),
                ),
              ),
              for (final e in _sections.entries)
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(e.value.$1, size: 34, color: Theme.of(context).colorScheme.primary),
                    title: Text(e.key, style: const TextStyle(fontSize: 20)),
                    subtitle: Text('${arabicNumber(e.value.$2.length)} أذكار'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ZikrPage(title: e.key, items: e.value.$2)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

class ZikrPage extends StatefulWidget {
  const ZikrPage({super.key, required this.title, required this.items});
  final String title;
  final List<Zikr> items;

  @override
  State<ZikrPage> createState() => _ZikrPageState();
}

class _ZikrPageState extends State<ZikrPage> {
  late final List<int> _done = List.filled(widget.items.length, 0);

  void _tap(int i) {
    if (_done[i] >= widget.items[i].$2) return;
    setState(() => _done[i]++);
    haptic(strong: _done[i] == widget.items[i].$2);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completedCount = [
      for (var i = 0; i < widget.items.length; i++)
        if (_done[i] >= widget.items[i].$2) 1,
    ].length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '${arabicNumber(completedCount)}/${arabicNumber(widget.items.length)}',
                style: const TextStyle(color: kGold, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          IconButton(
            tooltip: 'إعادة',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _done.fillRange(0, _done.length, 0)),
          ),
        ],
      ),
      body: Centered(
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: widget.items.length,
          itemBuilder: (_, i) {
            final (text, count) = widget.items[i];
            final finished = _done[i] >= count;
            return Card(
              color: finished ? scheme.primaryContainer : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _tap(i),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 21, height: 1.9)),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: _done[i] / count),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'نسخ الذكر',
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: text));
                              if (context.mounted) toast(context, 'تم نسخ الذكر');
                            },
                          ),
                          Text(
                            finished ? 'تم ✓' : '${arabicNumber(_done[i])} / ${arabicNumber(count)}',
                            style: TextStyle(color: scheme.primary, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 40),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

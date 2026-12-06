import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import 'main.dart';
import 'quran_page.dart';

class Prophet {
  const Prophet(this.name, this.hint, this.story, this.lessons, this.refs);
  final String name;
  final String hint;
  final List<String> story;
  final List<String> lessons;
  final List<(int, int, int)> refs; // سورة، من آية، إلى آية
}

const _prophets = <Prophet>[
  Prophet(
    'آدم عليه السلام',
    'أبو البشر',
    [
      'خلق الله آدم من طين، وأمر الملائكة أن يسجدوا له فسجدوا إلا إبليس استكبر وعصى.',
      'أسكنه الله وزوجه الجنة، وأباح لهما كل شيء إلا شجرة واحدة، فوسوس لهما الشيطان حتى أكلا منها.',
      'ندم آدم وزوجه وتابا، فتاب الله عليهما، ثم أهبطهما إلى الأرض لتبدأ حياة البشر فيها.',
    ],
    ['الشيطان عدو للإنسان فاحذره', 'باب التوبة مفتوح لمن أخطأ', 'الكِبر هو سبب هلاك إبليس'],
    [(2, 30, 39)],
  ),
  Prophet(
    'نوح عليه السلام',
    'أول الرسل إلى أهل الأرض',
    [
      'دعا نوح قومه إلى عبادة الله وحده زمنًا طويلًا، قال تعالى إنه لبث فيهم ألف سنة إلا خمسين عامًا.',
      'لم يؤمن معه إلا قليل، وسخر منه قومه، فأمره الله أن يصنع السفينة.',
      'جاء الطوفان فنجا نوح ومن آمن معه، وغرق الكافرون، ومنهم ابنه الذي لم يركب معهم.',
    ],
    ['الصبر الطويل على الدعوة', 'النجاة بالإيمان لا بالنسب'],
    [(11, 36, 48)],
  ),
  Prophet(
    'هود عليه السلام',
    'نبي قوم عاد',
    [
      'أرسل الله هودًا إلى عاد، وكانوا أقوياء يبنون العمران الضخم، فدعاهم إلى عبادة الله وترك الطغيان.',
      'كذّبوه واغتروا بقوتهم، فأهلكهم الله بريح صرصر عاتية، ونجّى هودًا والمؤمنين معه.',
    ],
    ['القوة لا تغني عن الله', 'عاقبة التكذيب هلاك'],
    [(7, 65, 72)],
  ),
  Prophet(
    'صالح عليه السلام',
    'نبي قوم ثمود',
    [
      'أرسله الله إلى ثمود، فطلبوا منه آية، فأخرج الله لهم ناقة وجعل لها شِرب يوم ولهم شِرب يوم.',
      'حذّرهم صالح من أن يمسّوها بسوء، لكنهم عقروها، فأخذتهم الصيحة وأصبحوا في ديارهم جاثمين.',
    ],
    ['مخالفة أمر الله لها عاقبتها', 'الآيات تُقام ليؤمن الناس'],
    [(11, 61, 68)],
  ),
  Prophet(
    'إبراهيم عليه السلام',
    'خليل الرحمن',
    [
      'دعا أباه وقومه إلى ترك عبادة الأصنام وعبادة الله وحده، وحاجّهم بالحجة والبرهان.',
      'حطّم أصنامهم، فألقوه في النار، فأمر الله النار أن تكون بردًا وسلامًا عليه.',
      'رفع القواعد من البيت مع ابنه إسماعيل، وابتلاه الله بذبح ابنه، فلما استسلما فداه الله بذبح عظيم.',
    ],
    ['التوكل على الله', 'الاستسلام لأمر الله والثقة بحكمته', 'الثبات على التوحيد أمام الضغوط'],
    [(21, 51, 70), (37, 99, 111)],
  ),
  Prophet(
    'لوط عليه السلام',
    'نبي أُرسل إلى قوم سدوم',
    [
      'دعا لوط قومه إلى ترك الفاحشة التي لم يسبقهم بها أحد، فأعرضوا عنه وهددوه.',
      'جاءته الملائكة، فأمره الله أن يخرج بأهله ليلًا إلا امرأته، ثم أمطر الله على القوم حجارة من سجّيل.',
    ],
    ['الثبات على الحق وإن قلّ أنصاره', 'الخيانة في الدين لا يغني عنها القرب من نبي'],
    [(11, 77, 83)],
  ),
  Prophet(
    'يوسف عليه السلام',
    'أحسن القصص',
    [
      'رأى يوسف في صغره رؤيا عظيمة، فحسده إخوته وألقوه في البئر، ثم التقطته قافلة وبيع في مصر.',
      'نشأ في بيت العزيز، وتعرض لفتنة امرأة العزيز فاستعصم، ثم دخل السجن ظلمًا وبقي فيه سنين.',
      'فسّر رؤيا الملك، فأخرجه الله من السجن ومكّن له في الأرض، وجمع الله شمله بأهله وإخوته بعد سنين طويلة.',
    ],
    ['العفة والتقوى سبب التمكين', 'الصبر على البلاء يعقبه فرج', 'العفو عند المقدرة'],
    [(12, 4, 22)],
  ),
  Prophet(
    'شعيب عليه السلام',
    'نبي أهل مدين',
    [
      'دعا أهل مدين إلى عبادة الله ونهاهم عن التطفيف في المكيال والميزان وبخس الناس أشياءهم.',
      'كذّبوه وهددوه، فأخذتهم الرجفة فأصبحوا في دارهم جاثمين.',
    ],
    ['الأمانة في البيع والشراء', 'الظلم في المعاملات سبب للهلاك'],
    [(11, 84, 95)],
  ),
  Prophet(
    'موسى عليه السلام',
    'كليم الله',
    [
      'وُلد موسى في زمن كان فرعون يقتل فيه أبناء بني إسرائيل، فأوحى الله إلى أمه أن تلقيه في اليمّ، فالتقطه آل فرعون وردّه الله إلى أمه.',
      'كبر وقتل رجلًا خطأً فخرج إلى مدين، ثم عاد وكلّمه الله عند الطور وأرسله إلى فرعون مع أخيه هارون.',
      'واجههما فرعون وكذّب بالآيات، فأمر الله موسى أن يسري بقومه، وشقّ لهم البحر فنجوا وغرق فرعون وجنوده.',
    ],
    ['الله يحفظ أولياءه من حيث لا يحتسبون', 'الطغيان مهما بلغ مصيره الزوال'],
    [(28, 7, 35)],
  ),
  Prophet(
    'داود عليه السلام',
    'النبي الملك',
    [
      'آتاه الله الملك والحكمة وفصل الخطاب، وسخّر معه الجبال والطير تسبّح، وألان له الحديد.',
      'جعله الله خليفة في الأرض وأمره أن يحكم بين الناس بالحق.',
    ],
    ['العدل أساس الحكم', 'الشكر على النعم'],
    [(38, 17, 26)],
  ),
  Prophet(
    'سليمان عليه السلام',
    'النبي الذي سُخّرت له الريح',
    [
      'ورث سليمان النبوة والملك عن أبيه داود، وعلّمه الله منطق الطير وسخّر له الجن والريح.',
      'ذكر القرآن قصة النملة التي حذّرت قومها، وقصة الهدهد الذي جاءه بخبر ملكة سبأ.',
    ],
    ['الملك لا يمنع الشكر والتواضع', 'الاستماع للصغير والضعيف خُلق كريم'],
    [(27, 15, 31)],
  ),
  Prophet(
    'أيوب عليه السلام',
    'نبي الصبر',
    [
      'ابتلاه الله في جسده وماله وأهله فصبر، ونادى ربه أنه مسّه الضر وهو أرحم الراحمين.',
      'فاستجاب الله له، وكشف ما به من ضر، وآتاه أهله ومثلهم معهم رحمة منه.',
    ],
    ['الصبر على المرض والابتلاء', 'الدعاء بلا يأس'],
    [(38, 41, 44)],
  ),
  Prophet(
    'يونس عليه السلام',
    'صاحب الحوت',
    [
      'أُرسل يونس إلى قومه فغادرهم مغاضبًا قبل أن يأذن الله له، فركب سفينة ثم التقمه الحوت.',
      'نادى في الظلمات أن لا إله إلا أنت سبحانك إني كنت من الظالمين، فنجّاه الله وأرسله إلى أكثر من مئة ألف فآمنوا.',
    ],
    ['التسبيح والاستغفار فرج من الكرب', 'الله يقبل التوبة'],
    [(37, 139, 148)],
  ),
  Prophet(
    'زكريا ويحيى عليهما السلام',
    'الدعاء الخفي',
    [
      'دعا زكريا ربه دعاءً خفيًا أن يرزقه ولدًا يرثه وقد كبر سنه وكانت امرأته عاقرًا.',
      'فبشّره الله بيحيى، وآتاه الحكم صبيًا، وكان بارًا بوالديه تقيًا.',
    ],
    ['لا يأس من رحمة الله', 'الدعاء بإخلاص'],
    [(19, 2, 15)],
  ),
  Prophet(
    'عيسى ابن مريم عليهما السلام',
    'كلمة الله ألقاها إلى مريم',
    [
      'اصطفى الله مريم وطهّرها، وبشّرتها الملائكة بكلمة منه اسمه المسيح عيسى ابن مريم.',
      'وُلد عيسى بأمر الله من غير أب، وتكلّم في المهد ليبرّئ أمه، وأيّده الله بالمعجزات بإذنه.',
    ],
    ['قدرة الله لا حدّ لها', 'العفة والتقوى شرف للمرأة والرجل'],
    [(19, 16, 34)],
  ),
  Prophet(
    'محمد صلى الله عليه وسلم',
    'خاتم الأنبياء والمرسلين',
    [
      'وُلد في مكة، ونزل عليه الوحي في غار حراء بقوله تعالى: اقرأ، فبدأت رسالته للعالمين.',
      'دعا قومه إلى التوحيد فأُوذي هو وأصحابه، ثم هاجر إلى المدينة وأسّس بها دولة الإسلام.',
      'ختم الله به الأنبياء، وجعل القرآن الكريم رسالته الخالدة.',
    ],
    ['اتباع السنة والاقتداء بالنبي', 'الصبر على الأذى في الدعوة'],
    [(96, 1, 5), (33, 40, 40)],
  ),
];

class StoriesPage extends StatefulWidget {
  const StoriesPage({super.key});

  @override
  State<StoriesPage> createState() => _StoriesPageState();
}

class _StoriesPageState extends State<StoriesPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = normalizeAr(_query.trim());
    final items = [
      for (var i = 0; i < _prophets.length; i++)
        if (q.isEmpty ||
            normalizeAr(_prophets[i].name).contains(q) ||
            normalizeAr(_prophets[i].hint).contains(q))
          (i, _prophets[i]),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('قصص الأنبياء')),
      body: Centered(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث عن قصة نبي...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (_, idx) {
                  final (i, p) = items[idx];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Text(arabicNumber(i + 1)),
                      ),
                      title: Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                      subtitle: Text(p.hint),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => ProphetPage(prophet: p))),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProphetPage extends StatelessWidget {
  const ProphetPage({super.key, required this.prophet});
  final Prophet prophet;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = prefs.getDouble('fontSize') ?? 26;
    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(t, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: scheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(prophet.name)),
      body: Centered(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(prophet.hint,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: kGold, fontWeight: FontWeight.bold)),
            title('القصة'),
            for (final t in prophet.story)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(t, style: const TextStyle(fontSize: 18, height: 1.9)),
              ),
            title('دروس وعبر'),
            for (final l in prophet.lessons)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, size: 20, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l, style: const TextStyle(fontSize: 17))),
                  ],
                ),
              ),
            title('من القرآن الكريم'),
            for (final (s, from, to) in prophet.refs)
              Card(
                color: scheme.surfaceContainerHighest,
                child: InkWell(
                  onTap: () => openSurah(context, s, from),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'سورة ${quran.getSurahNameArabic(s)} (${arabicNumber(from)}${to > from ? ' - ${arabicNumber(to)}' : ''})',
                          style: const TextStyle(color: kGold, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [for (var a = from; a <= to; a++) '${cleanVerse(s, a)} ﴿${arabicNumber(a)}﴾'].join(' '),
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontFamily: kQuranFont, fontSize: size - 4, height: 2),
                        ),
                        const SizedBox(height: 6),
                        const Text('اضغط لقراءة السورة كاملة', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const Text('ملخص مبسّط لما ورد في القرآن الكريم.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

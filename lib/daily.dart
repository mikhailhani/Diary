/// رسائل يومية قصيرة: أفكار أصلية وأسئلة للتأمل، لا اقتباسات منسوبة.
class DailyMessage {
  const DailyMessage(this.text, this.source);
  final String text;
  final String source;
}

const thoughts = <DailyMessage>[
  DailyMessage('ليس مطلوبًا أن تفهم حياتك كلها كي تعيش يومك بصدق.', 'تأمل مستقل'),
  DailyMessage('أحيانًا يكون التقدم أن ترى الشيء بوضوح، لا أن تغيّره فورًا.', 'تأمل مستقل'),
  DailyMessage('ما لا تستطيع قوله اليوم قد يصبح أوضح حين تمنحه وقتًا.', 'تأمل مستقل'),
  DailyMessage('لا تجعل لحظة واحدة تختصر حكاية أطول منها.', 'تأمل مستقل'),
  DailyMessage('الانتباه شكل هادئ من أشكال العناية.', 'تأمل مستقل'),
  DailyMessage('يمكنك أن تغيّر رأيك دون أن تنكر الشخص الذي كنت عليه.', 'تأمل مستقل'),
  DailyMessage('ليست كل الأسئلة أبوابًا إلى إجابة؛ بعضها نوافذ للرؤية.', 'تأمل مستقل'),
  DailyMessage('افهم حدودك كي تعرف أين تبدأ حريتك.', 'تأمل مستقل'),
  DailyMessage('الهدوء ليس غياب الأفكار، بل مساحة لا تتصارع فيها كلها.', 'تأمل مستقل'),
  DailyMessage('ما تمنحه من وقتك يكشف أحيانًا ما تعجز الكلمات عن قوله.', 'تأمل مستقل'),
  DailyMessage('لا تقِس عمق التجربة بسرعة قدرتك على شرحها.', 'تأمل مستقل'),
  DailyMessage('التغيير الصغير الذي تستطيع الاستمرار فيه أثمن من وعد كبير.', 'تأمل مستقل'),
  DailyMessage('قد يكون الإصغاء أفضل ما تضيفه إلى لحظة لا تملك حلها.', 'تأمل مستقل'),
  DailyMessage('لا يلزم أن تكون كاملًا كي تكون صادقًا.', 'تأمل مستقل'),
  DailyMessage('ذاكرتك جزء من قصتك، لكنها ليست القصة كلها.', 'تأمل مستقل'),
  DailyMessage('اترك لنفسك حق البداية من جديد دون ضجيج.', 'تأمل مستقل'),
  DailyMessage('الفكرة الجيدة لا تخاف من السؤال؛ بل تصبح أدق به.', 'تأمل مستقل'),
  DailyMessage('أحيانًا نحتاج إلى ترتيب ما نراه، لا إلى مزيد مما نراه.', 'تأمل مستقل'),
  DailyMessage('لا تخلط بين ما تشعر به الآن وبين ما سيكون دائمًا.', 'تأمل مستقل'),
  DailyMessage('كل عادة صغيرة تصنع شكلًا من أشكال المستقبل.', 'تأمل مستقل'),
];

const questions = <DailyMessage>[
  DailyMessage('ما الشيء الذي تراه اليوم بطريقة مختلفة عن الأمس؟', 'سؤال للتفكير'),
  DailyMessage('أي فكرة تتمسك بها لأنها صحيحة، وأيها تتمسك بها لأنها مألوفة؟', 'سؤال للتفكير'),
  DailyMessage('متى يكون الصمت اختيارًا، ومتى يصبح هروبًا؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي يستحق انتباهك فعلًا في هذه اللحظة؟', 'سؤال للتفكير'),
  DailyMessage('هل تحكم على نفسك بالمعيار نفسه الذي تستخدمه مع الآخرين؟', 'سؤال للتفكير'),
  DailyMessage('ما الفرق بين أن تكون وحدك وأن تشعر بالوحدة؟', 'سؤال للتفكير'),
  DailyMessage('أي جزء من يومك فعلته باختيارك، وأي جزء فعلته بالعادة؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي تخشى خسارته، وهل تعرف لماذا؟', 'سؤال للتفكير'),
  DailyMessage('هل تبحث عن الحقيقة أم عن راحة الوصول إلى نتيجة؟', 'سؤال للتفكير'),
  DailyMessage('ما الشيء الذي تؤجله رغم أنك تعرف قيمته؟', 'سؤال للتفكير'),
  DailyMessage('كيف تعرف أن رأيًا ما أصبح رأيك فعلًا؟', 'سؤال للتفكير'),
  DailyMessage('متى غيّرت تجربة بسيطة فهمك لشيء كبير؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي يمكنك تركه اليوم دون أن تخسر نفسك؟', 'سؤال للتفكير'),
  DailyMessage('هل تسمح للآخرين بأن يكونوا مختلفين دون أن تجعل اختلافهم تهديدًا؟', 'سؤال للتفكير'),
  DailyMessage('أي ذكرى تعود إليها، وما الذي تبحث عنه فيها؟', 'سؤال للتفكير'),
  DailyMessage('ما معنى أن تعيش يومًا يشبهك؟', 'سؤال للتفكير'),
  DailyMessage('هل تحتاج إلى إجابة الآن، أم إلى سؤال أفضل؟', 'سؤال للتفكير'),
  DailyMessage('ما الشيء الذي تفعله بدافع الخوف لا بدافع الرغبة؟', 'سؤال للتفكير'),
  DailyMessage('كيف يبدو النجاح إذا نزعت عنه توقعات الآخرين؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي تريد أن تتذكره عن هذا اليوم بعد عام؟', 'سؤال للتفكير'),
];

int dayNumber(DateTime date) => DateTime.utc(
  date.year, date.month, date.day,
).difference(DateTime.utc(2026)).inDays;

bool isQuestionDay(DateTime date) => dayNumber(date).isOdd;

DailyMessage messageFor(DateTime date) {
  final list = isQuestionDay(date) ? questions : thoughts;
  final index = (dayNumber(date).abs() ~/ 2) % list.length;
  return list[index];
}

/// 0 بالتناوب، 1 أفكار فقط، 2 أسئلة فقط.
bool showsQuestion(DateTime date, int mode) =>
    mode == 2 || (mode != 1 && isQuestionDay(date));

DailyMessage messageOf(DateTime date, int mode) {
  if (mode == 1) return thoughts[dayNumber(date).abs() % thoughts.length];
  if (mode == 2) return questions[dayNumber(date).abs() % questions.length];
  return messageFor(date);
}


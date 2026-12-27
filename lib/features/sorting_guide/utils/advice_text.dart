class AdviceText {
  const AdviceText({required this.title, required this.body});

  // Les commentaires suivent le format « Titre — Corps du conseil ».
  factory AdviceText.fromComment(int number, String? comment) {
    final String text = (comment ?? '').trim();
    const String separator = ' — ';
    final int index = text.indexOf(separator);
    if (index <= 0) {
      return AdviceText(title: 'Conseil n°$number', body: text);
    }
    return AdviceText(
      title: 'Conseil n°$number - ${text.substring(0, index).trim()}',
      body: text.substring(index + separator.length).trim(),
    );
  }

  final String title;
  final String body;
}

class EmphasisSegment {
  const EmphasisSegment(this.text, {required this.isBold});

  final String text;
  final bool isBold;
}

/// Decoupe un texte balise en `**gras**` (sous-ensemble Markdown des reponses).
List<EmphasisSegment> parseEmphasis(String source) {
  final List<String> parts = source.split('**');
  // Un nombre pair de morceaux trahit un `**` orphelin : texte affiche tel quel.
  if (parts.length.isEven) {
    return <EmphasisSegment>[EmphasisSegment(source, isBold: false)];
  }
  final List<EmphasisSegment> segments = <EmphasisSegment>[];
  for (int index = 0; index < parts.length; index++) {
    if (parts[index].isNotEmpty) {
      segments.add(EmphasisSegment(parts[index], isBold: index.isOdd));
    }
  }
  return segments;
}

String stripEmphasis(String source) =>
    parseEmphasis(source).map((EmphasisSegment s) => s.text).join();

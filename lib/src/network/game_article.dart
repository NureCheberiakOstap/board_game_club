/// Довідкова стаття про гру із зовнішнього джерела.
library;

/// Назви статей англомовної Вікіпедії для ігор клубу за ідентифікатором.
const articleTitles = {
  'каркасон-2000': 'Carcassonne (board game)',
  'брасс-бірмінгем-2018': 'Brass (board game)',
  'колонізатори-1995': 'Catan',
  'тераформування-марса-2016': 'Terraforming Mars (board game)',
  'виноробство-2013': 'Viticulture (board game)',
  'ґлумгейвен-2017': 'Gloomhaven',
  'азул-2017': 'Azul (board game)',
  'крила-2019': 'Wingspan (board game)',
  'серп-2016': 'Scythe (board game)',
  'загублені-міста-1999': 'Lost Cities',
  'агрікола-2007': 'Agricola (board game)',
};

/// Коротка довідка про гру: назва, опис, початок статті й посилання.
class const GameArticle({
  /// Назва статті.
  required final String title,

  /// Короткий опис одним рядком або `null`, якщо його немає.
  required final String? description,

  /// Перший абзац статті.
  required final String extract,

  /// Адреса статті.
  required final Uri url,
}) {
  /// Створює довідку з готових значень.
  this;

  /// Створює довідку з відповіді сервісу [json].
  ///
  /// Кидає [FormatException], якщо обов'язкового поля немає.
  factory GameArticle.fromJson(Map<String, dynamic> json) => switch (json) {
    {
      'title': final String title,
      'extract': final String extract,
      'content_urls': {'desktop': {'page': final String page}},
    } =>
      GameArticle(
        title: title,
        description: switch (json['description']) {
          final String description => description,
          _ => null,
        },
        extract: extract,
        url: Uri.parse(page),
      ),
    _ => throw const FormatException('немає title, extract або content_urls'),
  };
}

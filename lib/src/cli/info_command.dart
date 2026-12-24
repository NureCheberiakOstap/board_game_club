/// Команда з довідкою про ігри із зовнішнього REST API.
library;

import '../network/article_client.dart';
import '../network/article_exception.dart';
import '../network/game_article.dart';
import 'club_command.dart';

const _articleOption = 'article';

/// Команда `info`: довідка з Вікіпедії про одну чи кілька ігор.
class InfoCommand(super.context) extends ClubCommand {
  /// Створює команду та оголошує її опцію.
  this {
    argParser.addOption(
      _articleOption,
      abbr: 'a',
      valueHelp: 'назва',
      help: 'Назва статті, якщо для гри її не задано.',
    );
  }

  @override
  String get name => 'info';

  @override
  String get description =>
      'Показати довідку з Вікіпедії за ідентифікаторами ігор.';

  @override
  Future<int> run() async {
    final ids = options.rest;
    if (ids.isEmpty) usageException('Вкажіть ідентифікатор гри.');
    final httpClient = context.newClient();
    try {
      final client = ArticleClient(httpClient);
      var code = exitOk;
      for (final id in ids) {
        final result = await _show(client, id);
        if (result != exitOk) code = result;
      }
      return code;
    } finally {
      httpClient.close();
    }
  }

  Future<int> _show(ArticleClient client, String id) async {
    final game = await store.load(id);
    if (game == null) {
      context.err.writeln('Гри $id немає в колекції.');
      return exitFailure;
    }
    final title = options.option(_articleOption) ?? articleTitles[id];
    if (title == null) {
      context.err.writeln(
        'Для $id не задано статті, вкажіть --$_articleOption.',
      );
      return exitFailure;
    }
    try {
      final article = await client.fetch(title);
      context.out
        ..writeln('${game.title} (${game.year}): ${article.title}')
        ..writeln('  ${article.description ?? 'без опису'}')
        ..writeln('  ${article.extract}')
        ..writeln('  ${article.url}');
      return exitOk;
    } on ArticleException catch (e) {
      final kind = switch (e) {
        ConnectionFailure() => "Помилка з'єднання",
        StatusFailure(:final statusCode) => 'Помилка HTTP $statusCode',
        BodyFailure() => 'Помилка формату відповіді',
      };
      context.err.writeln('$kind: ${e.message}');
      return exitUnavailable;
    }
  }
}

/// Облік ігор клубу настільних ігор: фасад пакета.
///
/// Застосунок, приклади й тести імпортують лише цю бібліотеку, а
/// реалізація в `lib/src/` може змінюватися незалежно від них.
library;

export 'src/analytics/analytics.dart';
export 'src/analytics/report.dart';
export 'src/analytics/simulation.dart';
export 'src/async/async_experiments.dart';
export 'src/async/async_repository.dart';
export 'src/async/copy_events.dart';
export 'src/cli/club_command.dart';
export 'src/cli/club_runner.dart';
export 'src/data/game_reader.dart';
export 'src/data/game_store.dart';
export 'src/data/json_game_store.dart';
export 'src/data/sample_data.dart';
export 'src/model/complexity.dart';
export 'src/model/contact.dart';
export 'src/model/extensions.dart';
export 'src/model/game.dart';
export 'src/model/game_copy.dart';
export 'src/model/game_filter.dart';
export 'src/model/member.dart';
export 'src/model/repository.dart';
export 'src/model/validation.dart';
export 'src/network/article_client.dart';
export 'src/network/article_exception.dart';
export 'src/network/game_article.dart';
export 'src/server/game_router.dart';
export 'src/server/middleware.dart';
export 'src/server/server.dart';

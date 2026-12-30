import 'package:shared_preferences/shared_preferences.dart';

/// Persistent app preferences: onboarding, permission gate, language and
/// night mode so the user never repeats setup on every launch.
class StudioPrefs {
  StudioPrefs(this._prefs);

  final SharedPreferences _prefs;

  static Future<StudioPrefs> load() async =>
      StudioPrefs(await SharedPreferences.getInstance());

  bool get onboarded => _prefs.getBool('onboarded') ?? false;
  set onboarded(bool v) => _prefs.setBool('onboarded', v);

  bool get permissionsDone => _prefs.getBool('permissionsDone') ?? false;
  set permissionsDone(bool v) => _prefs.setBool('permissionsDone', v);

  String get lang => _prefs.getString('lang') ?? 'en';
  set lang(String v) => _prefs.setString('lang', v);

  bool get grayMode => _prefs.getBool('grayMode') ?? false;
  set grayMode(bool v) => _prefs.setBool('grayMode', v);

  bool get authed => _prefs.getBool('authed') ?? false;
  set authed(bool v) => _prefs.setBool('authed', v);

  bool get tutorialDone => _prefs.getBool('tutorialDone') ?? false;
  set tutorialDone(bool v) => _prefs.setBool('tutorialDone', v);

  String? get authToken => _prefs.getString('authToken');

  set authToken(String? v) =>
      v == null ? _prefs.remove('authToken') : _prefs.setString('authToken', v);

  /// Bot job ids the app already downloaded.
  Set<String> get botSeen =>
      (_prefs.getStringList('botSeen') ?? <String>[]).toSet();

  Future<void> addBotSeen(Iterable<String> ids) {
    final List<String> list = botSeen.toList();
    for (final String id in ids) {
      if (!list.contains(id)) list.add(id);
    }
    return _prefs.setStringList(
        'botSeen', list.length > 200 ? list.sublist(list.length - 200) : list);
  }
}

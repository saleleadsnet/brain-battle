import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/services/backend/backend.dart';

/// [Backend] against the Firebase emulators over plain HTTP. The Firebase
/// plugins only run on a phone; this speaks the same protocols, so the app's
/// controllers can be tested against the real functions and rules.
class EmulatorBackend implements Backend {
  EmulatorBackend(this.googleSub);

  static const _project = 'demo-brain-battle';

  /// The fake Google account this player would choose.
  final String googleSub;
  final _http = HttpClient();
  String? _token;
  BackendUser? _user;

  Future<(int, Object?)> _post(String url, Object body, {bool signed = false}) async {
    final request = await _http.postUrl(Uri.parse(url));
    request.headers.contentType = ContentType.json;
    if (signed && _token != null) request.headers.set('Authorization', 'Bearer $_token');
    request.write(jsonEncode(body));
    final response = await request.close();
    return (response.statusCode, jsonDecode(await utf8.decodeStream(response)) as Object?);
  }

  Future<Map<String, Object?>> _auth(String method, Map<String, Object?> body) async {
    final (status, reply) = await _post(
      'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:$method?key=emulator',
      {...body, 'returnSecureToken': true},
    );
    final json = Map<String, Object?>.from(reply! as Map);
    if (status != 200) throw StateError('$method: $json');
    if (json['idToken'] != null) _token = json['idToken']! as String;
    return json;
  }

  Future<BackendUser> _google({required bool link}) async {
    final idToken = jsonEncode({
      'sub': googleSub,
      'email': '$googleSub@example.com',
      'email_verified': true,
    });
    final reply = await _auth('signInWithIdp', {
      if (link) 'idToken': _token,
      'postBody': 'id_token=${Uri.encodeQueryComponent(idToken)}&providerId=google.com',
      'requestUri': 'http://localhost',
      'returnIdpCredential': true,
    });
    if (reply['errorMessage'] == 'FEDERATED_USER_ID_ALREADY_LINKED') {
      throw const BackendException(BackendException.googleInUse);
    }
    return _user = BackendUser(uid: reply['localId']! as String, isGuest: false);
  }

  @override
  bool get isConfigured => true;

  @override
  Future<BackendUser?> currentUser() async => _user;

  @override
  Future<BackendUser> ensureSignedIn() async {
    if (_user != null) return _user!;
    final reply = await _auth('signUp', {});
    return _user = BackendUser(uid: reply['localId']! as String, isGuest: true);
  }

  @override
  Future<BackendUser> signInWithGoogle() => _google(link: _user != null);

  @override
  Future<BackendUser> switchToGoogle() => _google(link: false);

  @override
  Future<void> signOut() async => _user = _token = null;

  @override
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]) async {
    final (_, reply) = await _post('http://127.0.0.1:5001/$_project/us-central1/$name', {
      'data': data,
    }, signed: true);
    final json = reply! as Map;
    final error = json['error'] as Map?;
    if (error != null) {
      throw BackendException((error['details'] as Map?)?['reason'] as String? ?? '$error');
    }
    return Map<String, Object?>.from(json['result']! as Map);
  }

  /// The same query as [Backend.leaderboard] in the app, so the emulator
  /// checks it against the security rules and indexes.
  @override
  Future<LeaderboardPage> leaderboard(String board, {required int limit, Object? after}) async {
    Map<String, Object?> by(String field, String direction) => {
      'field': {'fieldPath': field},
      'direction': direction,
    };
    final (status, reply) = await _post(
      'http://127.0.0.1:8080/v1/projects/$_project/databases/(default)/documents'
      '/leaderboards/$board:runQuery',
      {
        'structuredQuery': {
          'from': [
            {'collectionId': 'entries'},
          ],
          'orderBy': [
            by('score', 'DESCENDING'),
            by('totalTimeMs', 'ASCENDING'),
            by('submittedAt', 'ASCENDING'),
          ],
          'limit': limit,
          'offset': after ?? 0,
        },
      },
      signed: true,
    );
    if (status != 200) throw StateError('leaderboard: $reply');
    final entries = [
      for (final row in reply! as List)
        if ((row as Map)['document'] case {'name': final String name, 'fields': final Map f})
          LeaderboardEntry(
            uid: name.split('/').last,
            displayName: (f['displayName'] as Map)['stringValue'] as String,
            avatarId: (f['avatarId'] as Map)['stringValue'] as String,
            score: int.parse((f['score'] as Map)['integerValue'] as String),
            totalTimeMs: int.parse((f['totalTimeMs'] as Map)['integerValue'] as String),
          ),
    ];
    return LeaderboardPage(
      entries: entries,
      next: entries.length < limit ? null : (after as int? ?? 0) + limit,
    );
  }
}

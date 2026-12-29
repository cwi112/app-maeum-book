// 기능별 기획 · 디자인 페이지(capture.dart)가 화면을 원하는 상태로 만들 때 쓰는 준비물과 손동작
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/data/database/app_database.dart' show EventPhotosCompanion, EventsCompanion;
import 'package:maeum_book/router/app_router.dart';

import '../../test/fakes/fake_app_update_repository.dart';
import '../../test/fakes/fake_auth_repository.dart';
import '../../test/fakes/fake_notice_repository.dart';
import '../../test/fakes/fake_photo_picker.dart';
import '../../test/fakes/fake_remote_ledger_store.dart';
import '../support.dart';

/// 처음에 넣어 둘 장부
enum SpecData { none, samples }

/// 화면 상태 하나: 언제 이렇게 보이는지(기획)와 그 상태를 만드는 방법(손동작)
class SpecState {
  const SpecState(
    this.id,
    this.title, {
    required this.when,
    this.points = const [],
    this.data = SpecData.samples,
    this.member = false,
    this.start = false,
    this.dark = false,
    this.platform = TargetPlatform.iOS,
    this.height = 852,
    this.before,
    this.tab,
    this.push,
    this.act,
  });

  final String id;
  final String title;

  /// 이 화면이 나오는 조건
  final String when;

  /// 이 상태에서 알아 둘 규칙
  final List<String> points;

  final SpecData data;

  /// true면 로그인한 회원, false면 비회원
  final bool member;

  /// true면 앱을 처음 켠 상태 (시작 화면부터)
  final bool start;

  /// true면 화면 모드를 다크로 골라 둔 상태
  final bool dark;
  final TargetPlatform platform;

  /// 화면 높이. 긴 화면을 끝까지 보여 줄 때만 키운다.
  final double height;

  /// 앱을 켜기 전에 할 준비 (공지 넣기, 인터넷 끊기 등)
  final Future<void> Function(SpecEnv env)? before;
  final String? tab;
  final String Function(SpecEnv env)? push;

  /// 화면을 연 뒤 할 손동작
  final Future<void> Function(SpecEnv env)? act;
}

/// 기능 안의 작은 묶음 (예: 공지 창 / 공지사항 목록)
class SpecGroup {
  const SpecGroup(this.title, this.states);
  final String title;
  final List<SpecState> states;
}

/// 조건표 하나 (예: 공지 칸 값에 따라 보이는 곳)
class SpecTable {
  const SpecTable(this.title, this.head, this.rows);
  final String title;
  final List<String> head;
  final List<List<String>> rows;
}

/// 기능 하나
class SpecFeature {
  const SpecFeature(
    this.id,
    this.name, {
    required this.purpose,
    required this.entry,
    required this.flow,
    required this.rules,
    required this.design,
    this.tables = const [],
    this.inOrder = true,
    required this.groups,
  });

  final String id;
  final String name;
  final String purpose;

  /// 들어가는 곳
  final String entry;
  final List<String> flow;

  /// flow가 순서대로 하는 일이면 true(화살표로 잇기), 화면을 이루는 칸이면 false
  final bool inOrder;
  final List<String> rules;
  final List<String> design;

  /// 조건표
  final List<SpecTable> tables;
  final List<SpecGroup> groups;
}

/// 저장 · 삭제 · 업로드를 원하는 만큼 붙잡아 둘 수 있는 가짜 서버 ("저장 중" 화면용)
class HoldingStore extends FakeRemoteLedgerStore {
  Completer<void>? hold;

  Future<void> _wait() async => hold?.future;

  @override
  Future<void> upsert({
    List<EventType> types = const [],
    List<LedgerEvent> events = const [],
    List<LedgerEntry> entries = const [],
    List<EventPhoto> photos = const [],
  }) async {
    await _wait();
    await super.upsert(types: types, events: events, entries: entries, photos: photos);
  }

  @override
  Future<void> delete({
    List<int> typeIds = const [],
    List<int> eventIds = const [],
    List<int> entryIds = const [],
    List<int> photoIds = const [],
  }) async {
    await _wait();
    await super.delete(typeIds: typeIds, eventIds: eventIds, entryIds: entryIds, photoIds: photoIds);
  }

  @override
  Future<void> uploadPhoto(int photoId, {required Uint8List image, required Uint8List thumb}) async {
    await _wait();
    await super.uploadPhoto(photoId, image: image, thumb: thumb);
  }
}

class HoldingAuth extends FakeAuthRepository {
  Completer<void>? hold;

  @override
  Future<void> signInWithKakao() async {
    await hold?.future;
    await super.signInWithKakao();
  }

  @override
  Future<void> linkApple() async {
    await hold?.future;
    await super.linkApple();
  }

  @override
  Future<void> deleteAccount({Future<void> Function()? beforeDelete}) async {
    await hold?.future;
    await super.deleteAccount(beforeDelete: beforeDelete);
  }
}

/// 앨범에서 화환 그림을 고른 것처럼 돌려준다.
class WreathPicker extends FakePhotoPicker {
  @override
  Future<List<Uint8List>> pickFromAlbum({required int limit}) async => [
    for (var i = 0; i < nextCount.clamp(0, limit); i++) wreathPhoto(i, 800),
  ];
}

class HoldingNotices extends FakeNoticeRepository {
  Completer<void>? hold;

  @override
  Future<List<AppNotice>> fetchAll() async {
    await hold?.future;
    return super.fetchAll();
  }
}

class SpecUpdates extends FakeAppUpdateRepository {
  AppUpdateResult result = const AppUpToDate();
  Completer<void>? hold;

  @override
  Future<String> currentVersion() async => '1.2.15';

  @override
  Future<AppUpdateResult> check() async {
    await hold?.future;
    return result;
  }
}

/// 상태 하나를 만드는 동안 쓰는 준비물
class SpecEnv {
  SpecEnv({required this.tester, required this.guestDb, required this.memberDb, required this.photoRoot});

  static const memberId = 'test-user'; // FakeAuthRepository가 쓰는 회원 번호

  final WidgetTester tester;
  final AppDatabase guestDb;
  final AppDatabase memberDb;
  final Directory photoRoot;
  final server = HoldingStore();
  final auth = HoldingAuth();
  final notices = HoldingNotices();
  final updates = SpecUpdates();
  final picker = WreathPicker();

  /// 인터넷 연결 알림 (정리는 [close]에서)
  final StreamController<bool> online = StreamController<bool>.broadcast();
  late ProviderContainer container;
  bool member = false;

  /// before에서 찾아 둔 행사 · 기록 번호 (push · act에서 쓴다)
  int target = 0;

  AppDatabase get db => member ? memberDb : guestDb;

  /// 붙잡아 둔 일(저장 중 · 불러오는 중)을 놓아준다.
  void release() {
    for (final hold in [server.hold, auth.hold, notices.hold, updates.hold]) {
      if (hold != null && !hold.isCompleted) hold.complete();
    }
  }

  Future<void> close() async {
    await guestDb.close();
    await memberDb.close();
    await online.close();
  }

  // ── 준비 ──────────────────────────────

  Future<T> real<T>(Future<T> Function() task) async => (await tester.runAsync(task)) as T;

  /// 샘플 장부의 행사 번호
  Future<int> eventId(String title) async =>
      (await real(() => db.select(db.events).get())).firstWhere((e) => e.title == title).id;

  Future<int> addEvent(String title, {int typeId = 7}) => real(
    () => db.eventDao.insertEvent(
      EventsCompanion.insert(title: title, eventTypeId: typeId, date: DateTime.now().dateOnly),
    ),
  );

  Future<void> addSent({String name = '김민준'}) => real(
    () => LedgerRepository(db.ledgerDao).add(
      direction: RecordDirection.sent,
      eventTypeId: 1,
      personName: name,
      amount: 100000,
      date: DateTime.now().dateOnly,
    ),
  );

  /// 행사에 화환 사진을 [count]장 넣는다. 앞의 [linked]장은 받은 기록과 연결하고, 마지막 장은 보낸 분을 비워 둔다.
  Future<void> addPhotos(int eventId, int count, {int linked = 3}) => real(() async {
    final givers = await db.eventDao.watchEntries(eventId).first;
    final folder = Directory('${photoRoot.path}/${member ? memberId : 'guest'}')..createSync(recursive: true);
    final pictures = [for (var i = 0; i < 4; i++) (wreathPhoto(i, 800), wreathPhoto(i, 300))];
    for (var i = 0; i < count; i++) {
      final giver = i < linked ? givers[i] : null;
      final id = await db.eventPhotoDao.insertPhoto(
        EventPhotosCompanion.insert(
          eventId: eventId,
          senderName: Value(giver?.personName),
          entryId: Value(giver?.id),
          memo: Value(i == 0 ? '3단 축하 화환' : null),
        ),
      );
      File('${folder.path}/$id.jpg').writeAsBytesSync(pictures[i % 4].$1);
      File('${folder.path}/${id}_thumb.jpg').writeAsBytesSync(pictures[i % 4].$2);
    }
  });

  /// 회원 장부는 서버가 원본이라, 기기 장부와 같은 내용을 가짜 서버에도 넣어 둔다.
  Future<void> copyToServer(AppDatabase from, {int? maxEntries}) => real(() async {
    final entries = await from.select(from.ledgerEntries).get();
    await server.upsert(
      types: await from.select(from.eventTypes).get(),
      events: await from.select(from.events).get(),
      entries: maxEntries == null ? entries : entries.take(maxEntries).toList(),
      photos: await from.select(from.eventPhotos).get(),
    );
  });

  // ── 손동작 ─────────────────────────────

  /// DB · 그림 읽기가 끝나고 움직임이 멈출 때까지 기다린다. (안내 띠는 2초 뒤 사라지므로 그보다 짧게)
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// [time]만큼 지난 것으로 친다. (안내 띠를 사라지게 하거나, 오래 걸리는 상황)
  Future<void> wait(Duration time) async {
    await tester.pump(time);
    await settle();
  }

  /// 화면 밖에 있을 때만 그 자리까지 내려간다. (이미 보이면 화면을 움직이지 않는다)
  Future<void> _reveal(Finder finder) async {
    if (finder.hitTestable().evaluate().isNotEmpty) return;
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tapOn(Finder finder) async {
    await _reveal(finder);
    await tester.tap(finder);
    await settle();
  }

  /// 화면 아래에 있어 아직 만들어지지 않은 칸이면 내려가서 누른다.
  Future<void> tap(String testId) async {
    final finder = find.bySemanticsIdentifier(testId);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).hitTestable().first);
    }
    await tapOn(finder);
  }

  /// 사진 파일처럼 실제 시간이 걸리는 일: 누른 뒤 [until]이 보일 때까지 기다린다.
  Future<void> tapOnSlow(String testId, {required Finder until}) async {
    await tap(testId);
    for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(until, findsOneWidget);
    // 새로 넣은 사진이 그려질 시간
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapText(String text) => tapOn(find.text(text).last);

  Future<void> type(String testId, String text) async {
    await tester.enterText(
      find.descendant(of: find.bySemanticsIdentifier(testId), matching: find.byType(EditableText)),
      text,
    );
    await settle();
  }

  /// 목록 한 줄을 왼쪽으로 밀어 버튼을 꺼낸다.
  Future<void> swipe(Finder tile) async {
    await _reveal(tile);
    await tester.drag(tile, const Offset(-250, 0));
    await settle();
  }

  /// 목록을 [distance]만큼 내린다. ([row]는 목록 안의 한 줄)
  Future<void> scroll(Finder row, double distance) async {
    await tester.drag(row, Offset(0, -distance));
    await settle();
  }

  Future<void> push(String route) async {
    unawaited(container.read(appRouterProvider).push(route));
    await settle();
  }
}

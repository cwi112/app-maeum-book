import 'package:drift/drift.dart';
import 'package:maeum_book/data/database/app_database.dart';
import 'package:maeum_book/data/remote/remote_ledger_store.dart';

/// 저장 · 수정 · 삭제를 "회원이면 서버에도" 반영하는 공통 규칙. (Repository들이 같이 쓴다)
///
/// | 상태 | [remote] | 동작 |
/// |---|---|---|
/// | 비로그인 | null | 기기 DB에만 쓴다 (한 트랜잭션) |
/// | 로그인 | 있음 | 기기 DB에 쓰고 **같은 트랜잭션 안에서** 서버에 보낸다. 서버가 실패하면(인터넷 없음 등) 기기 쪽도 취소된다 |
///
/// 그래서 회원의 기기 사본은 항상 서버 원본과 같고, 인터넷이 없으면 저장되지 않는다. ([NetworkException])
mixin RemoteFirstWrite {
  AppDatabase get db;

  RemoteLedgerStore? get remote;

  /// [local]로 기기 DB를 바꾸고, 회원이면 [push]로 서버에 보낸다. 둘 다 성공해야 남는다.
  Future<T> write<T>(Future<T> Function() local, Future<void> Function(T result, RemoteLedgerStore remote) push) async {
    final server = remote;
    // 비로그인도 트랜잭션으로 묶는다. 화면은 트랜잭션이 끝난 뒤에 바뀐 것을 알게 되므로, 사진처럼 "정보 저장 → 파일 저장"이
    // 이어질 때 파일이 없는 중간 상태가 화면에 보이지 않는다. 중간에 실패하면 정보도 함께 되돌려진다.
    if (server == null) return db.transaction(local);
    return db.transaction(() async {
      final result = await local();
      await push(result, server);
      // 서버에서 받아 오는 중이었다면 다시 받게 한다. (LedgerSync.pull)
      // ⚠️ 트랜잭션 **안에서** 올린다. 끝난 뒤에 올리면, 이 저장이 끝나기를 기다리던 "장부 덮어쓰기"가
      // 숫자가 바뀌기 전에 먼저 실행돼서 방금 저장한 것(예: 앨범에서 고른 사진)을 지울 수 있다.
      // 저장이 실패해 되돌려져도 숫자만 하나 더 올라갈 뿐이라 괜찮다. (한 번 더 받아 올 뿐)
      LocalWrites.bump();
      return result;
    });
  }

  /// 새 행의 id. 비로그인은 기기 DB가 1, 2, 3… 자동으로, 회원은 서버와 겹치지 않는 임의의 수.
  Value<int> newIdValue() {
    final server = remote;
    return server == null ? const Value.absent() : Value(server.newId());
  }
}

/// 회원 장부를 이 기기에서 바꾼 횟수. (앱이 켜져 있는 동안만 센다)
///
/// 서버에서 장부를 받아 오는 데는 시간이 걸린다. 그 사이에 사용자가 기록을 저장하면, 받아 온 장부(저장 전 모습)로
/// 기기 사본을 덮어써서 방금 저장한 기록이 잠깐 사라질 수 있다. 받아 오기 전후로 이 숫자가 바뀌었으면 다시 받는다.
abstract final class LocalWrites {
  static int _version = 0;

  static int get version => _version;

  static void bump() => _version++;
}

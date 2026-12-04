import 'package:app/features/role/domain/teacher_access.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:app/features/role/state/role_session.dart';
import 'package:app/features/role/state/teacher_access_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_clock.dart';

class _CountingVerifier implements TeacherAccessCodeVerifier {
  _CountingVerifier(this.expected);

  final String? expected;
  int calls = 0;

  @override
  bool get isConfigured => expected != null;

  @override
  Future<AccessDecision> verify(String code) async {
    calls++;
    if (expected == null) return AccessDecision.notConfigured;
    return code == expected ? AccessDecision.granted : AccessDecision.denied;
  }
}

class _ThrowingVerifier implements TeacherAccessCodeVerifier {
  @override
  bool get isConfigured => true;

  @override
  Future<AccessDecision> verify(String code) async => throw StateError('gagal');
}

void main() {
  group('UserRole', () {
    test('dua peran dengan label Indonesia', () {
      expect(UserRole.values, <UserRole>[UserRole.student, UserRole.teacher]);
      expect(UserRole.student.label, 'Murid');
      expect(UserRole.teacher.label, 'Guru');
      expect(UserRole.teacher.isTeacher, isTrue);
      expect(UserRole.student.isStudent, isTrue);
    });
  });

  group('RoleSession', () {
    test('awalnya tanpa peran; masuk sebagai murid atau guru memberi tahu pendengar', () {
      final RoleSession session = RoleSession();
      addTearDown(session.dispose);
      int notified = 0;
      session.addListener(() => notified++);
      expect(session.hasRole, isFalse);
      session.enterStudent();
      expect(session.role, UserRole.student);
      expect(session.isStudent, isTrue);
      expect(notified, 1);
      session.enterStudent();
      expect(notified, 1);
    });

    test('leave menghapus peran dan menjalankan pembersihan state sementara', () {
      int cleared = 0;
      final RoleSession session = RoleSession(onRoleCleared: () => cleared++);
      addTearDown(session.dispose);
      session.enterTeacher();
      expect(session.isTeacher, isTrue);
      expect(cleared, 0);
      session.leave();
      expect(session.role, isNull);
      expect(cleared, 1);
      session.leave();
      expect(cleared, 1);
    });

    test('berganti langsung antarperan juga membersihkan state peran lama', () {
      int cleared = 0;
      final RoleSession session = RoleSession(onRoleCleared: () => cleared++);
      addTearDown(session.dispose);
      session.enterTeacher();
      session.enterStudent();
      expect(cleared, 1);
      expect(session.role, UserRole.student);
    });
  });

  group('ConfiguredCodeVerifier', () {
    test('kode benar diterima, kode salah ditolak, spasi tepi diabaikan', () async {
      final ConfiguredCodeVerifier verifier = ConfiguredCodeVerifier('rahasia-123');
      expect(verifier.isConfigured, isTrue);
      expect(await verifier.verify('rahasia-123'), AccessDecision.granted);
      expect(await verifier.verify('  rahasia-123 '), AccessDecision.granted);
      expect(await verifier.verify('rahasia-124'), AccessDecision.denied);
      expect(await verifier.verify('rahasia-12'), AccessDecision.denied);
      expect(await verifier.verify('rahasia-1234'), AccessDecision.denied);
      expect(await verifier.verify(''), AccessDecision.denied);
    });

    test('tanpa konfigurasi akses gagal aman dan tidak ada kode bawaan yang dikenal', () async {
      for (final String? configured in <String?>[null, '', '   ']) {
        final ConfiguredCodeVerifier verifier = ConfiguredCodeVerifier(configured);
        expect(verifier.isConfigured, isFalse);
        for (final String guess in <String>['', 'guru', 'admin', '1234', 'viswa', 'password']) {
          expect(await verifier.verify(guess), AccessDecision.notConfigured);
        }
      }
    });

    test('build tanpa --dart-define tidak memiliki kode guru', () {
      expect(ConfiguredCodeVerifier.fromEnvironment().isConfigured, isFalse);
    });
  });

  group('TeacherAccessController', () {
    late FakeClock clock;
    late RoleSession roles;
    late _CountingVerifier verifier;
    late TeacherAccessController access;

    setUp(() {
      clock = FakeClock();
      roles = RoleSession();
      verifier = _CountingVerifier('kode-benar');
      access = TeacherAccessController(
        verifier: verifier,
        clock: clock,
        onGranted: roles.enterTeacher,
        minCheck: Duration.zero,
      );
    });

    tearDown(() {
      access.dispose();
      roles.dispose();
    });

    test('kode kosong ditolak tanpa memanggil verifier dan tanpa mengurangi percobaan', () async {
      await access.submit('   ');
      expect(access.status, TeacherAccessStatus.empty);
      expect(verifier.calls, 0);
      expect(access.attemptsLeft, 5);
    });

    test('kode benar memberi akses guru', () async {
      await access.submit('kode-benar');
      expect(access.status, TeacherAccessStatus.granted);
      expect(roles.role, UserRole.teacher);
    });

    test('kode salah: pesan galat, sisa percobaan berkurang, peran tetap kosong', () async {
      await access.submit('salah');
      expect(access.status, TeacherAccessStatus.denied);
      expect(access.attemptsLeft, 4);
      expect(roles.hasRole, isFalse);
      await access.submit('kode-benar');
      expect(roles.isTeacher, isTrue);
      expect(access.attemptsLeft, 5);
    });

    test('lima kali salah mengunci; selama terkunci verifier tidak dipanggil', () async {
      for (int i = 0; i < 5; i++) {
        await access.submit('salah-$i');
      }
      expect(access.status, TeacherAccessStatus.locked);
      expect(access.isLocked, isTrue);
      expect(access.lockRemaining, const Duration(seconds: 30));
      final int callsAtLock = verifier.calls;
      await access.submit('kode-benar');
      expect(verifier.calls, callsAtLock);
      expect(roles.hasRole, isFalse);
      expect(access.status, TeacherAccessStatus.locked);
    });

    test('kunci berakhir seiring waktu lalu kode benar diterima', () async {
      for (int i = 0; i < 5; i++) {
        await access.submit('salah');
      }
      clock.advanceSeconds(29);
      expect(access.isLocked, isTrue);
      clock.advanceSeconds(2);
      expect(access.isLocked, isFalse);
      access.refreshLock();
      expect(access.status, TeacherAccessStatus.idle);
      await access.submit('kode-benar');
      expect(roles.isTeacher, isTrue);
    });

    test('kunci berlipat pada pengulangan dan dibatasi maksimum', () async {
      Future<void> burnAttempts() async {
        for (int i = 0; i < 5; i++) {
          await access.submit('salah');
        }
      }

      await burnAttempts();
      expect(access.lockRemaining, const Duration(seconds: 30));
      clock.advanceSeconds(31);
      await burnAttempts();
      expect(access.lockRemaining, const Duration(seconds: 60));
      clock.advanceSeconds(61);
      await burnAttempts();
      expect(access.lockRemaining, const Duration(seconds: 120));
      for (int round = 0; round < 6; round++) {
        clock.advanceSeconds(400);
        await burnAttempts();
      }
      expect(access.lockRemaining, lessThanOrEqualTo(const Duration(minutes: 5)));
    });

    test('keluar dari peran tidak menghapus kunci tetapi mengembalikan status ke idle', () async {
      for (int i = 0; i < 5; i++) {
        await access.submit('salah');
      }
      access.reset();
      expect(access.status, TeacherAccessStatus.idle);
      expect(access.isLocked, isTrue);
      await access.submit('kode-benar');
      expect(roles.hasRole, isFalse);
    });

    test('tidak terkonfigurasi: pesan konfigurasi, tidak pernah memberi akses', () async {
      final TeacherAccessController none = TeacherAccessController(
        verifier: _CountingVerifier(null),
        clock: clock,
        onGranted: roles.enterTeacher,
        minCheck: Duration.zero,
      );
      addTearDown(none.dispose);
      expect(none.isConfigured, isFalse);
      await none.submit('apa-saja');
      expect(none.status, TeacherAccessStatus.notConfigured);
      expect(roles.hasRole, isFalse);
    });

    test('verifier yang gagal diperlakukan sebagai penolakan', () async {
      final TeacherAccessController broken = TeacherAccessController(
        verifier: _ThrowingVerifier(),
        clock: clock,
        onGranted: roles.enterTeacher,
        minCheck: Duration.zero,
      );
      addTearDown(broken.dispose);
      await broken.submit('x');
      expect(broken.status, TeacherAccessStatus.denied);
      expect(roles.hasRole, isFalse);
    });

    test('pengiriman ganda saat memeriksa diabaikan', () async {
      final TeacherAccessController slow = TeacherAccessController(
        verifier: verifier,
        clock: clock,
        onGranted: roles.enterTeacher,
        minCheck: const Duration(milliseconds: 50),
      );
      addTearDown(slow.dispose);
      final Future<void> first = slow.submit('kode-benar');
      expect(slow.isVerifying, isTrue);
      await slow.submit('kode-benar');
      await first;
      expect(verifier.calls, 1);
    });

    test('status verifikasi tampil selama pemeriksaan minimum berjalan', () async {
      final List<TeacherAccessStatus> seen = <TeacherAccessStatus>[];
      final TeacherAccessController slow = TeacherAccessController(
        verifier: verifier,
        clock: clock,
        onGranted: roles.enterTeacher,
        minCheck: const Duration(milliseconds: 20),
      );
      addTearDown(slow.dispose);
      slow.addListener(() => seen.add(slow.status));
      await slow.submit('salah');
      expect(seen, <TeacherAccessStatus>[
        TeacherAccessStatus.verifying,
        TeacherAccessStatus.denied,
      ]);
    });
  });
}

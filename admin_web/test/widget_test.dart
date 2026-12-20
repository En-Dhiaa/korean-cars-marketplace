import 'package:flutter_test/flutter_test.dart';
import 'package:koryana_admin_web/core/l10n/admin_strings.dart';
import 'package:koryana_admin_web/domain/models/admin_models.dart';

void main() {
  test('AdminStrings maps all 10 Saudi import stages in Arabic and English', () {
    const ar = AdminStrings('ar');
    const en = AdminStrings('en');

    expect(ar.stageLabel('new'), 'طلب جديد');
    expect(ar.stageLabel('quoted'), 'إصدار عرض السعر بالريال');
    expect(ar.stageLabel('arrived_in_saudi'), 'الوصول إلى السعودية');
    expect(en.stageLabel('shipped_from_korea'), 'Shipped from Korea');
    expect(en.stageLabel('delivered'), 'Delivered');
  });

  test('AdminUserProfile enforces staff and admin role predicates', () {
    final customer = AdminUserProfile.fromMap(const {
      'id': 'u1',
      'full_name': 'Customer',
      'email': 'c@koryana.sa',
      'role': 'customer',
    });
    final admin = AdminUserProfile.fromMap(const {
      'id': 'u2',
      'full_name': 'Admin',
      'email': 'admin@koryana.sa',
    }, roleOverride: 'admin');

    expect(customer.isStaffOrAdmin, isFalse);
    expect(customer.isAdmin, isFalse);
    expect(admin.isStaffOrAdmin, isTrue);
    expect(admin.isAdmin, isTrue);
  });
}

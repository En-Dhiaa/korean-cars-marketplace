class AdminStrings {
  final String lang;
  const AdminStrings(this.lang);

  bool get isAr => lang != 'en';

  String t(String ar, String en) => isAr ? ar : en;

  static const List<(String code, String ar, String en)> orderStages = [
    ('new', 'طلب جديد', 'New Order'),
    ('in_review', 'مراجعة الطلب', 'In Review'),
    ('vehicle_confirmed', 'تأكيد السيارة في كوريا', 'Vehicle Confirmed'),
    ('quoted', 'إصدار عرض السعر بالريال', 'Price Quoted (SAR)'),
    ('customer_approved', 'موافقة العميل', 'Customer Approved'),
    ('purchase_confirmed', 'تأكيد الشراء', 'Purchase Confirmed'),
    ('shipped_from_korea', 'الشحن البحري من كوريا', 'Shipped from Korea'),
    ('customs_clearance', 'التخليص الجمركي', 'Customs Clearance'),
    ('arrived_in_saudi', 'الوصول إلى السعودية', 'Arrived in Saudi Arabia'),
    ('delivered', 'تم التسليم للعميل', 'Delivered'),
    ('cancelled', 'ملغي', 'Cancelled'),
  ];

  String stageLabel(String code) {
    for (final s in orderStages) {
      if (s.$1 == code) return isAr ? s.$2 : s.$3;
    }
    return code;
  }
}

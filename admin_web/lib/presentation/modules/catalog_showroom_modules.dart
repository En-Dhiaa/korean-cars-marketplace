import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/admin_strings.dart';
import '../../data/repositories/admin_supabase_repository.dart';
import '../../domain/models/admin_models.dart';

// =============================================================================
// MODULE 3: ENCAR VEHICLE MANAGEMENT
// =============================================================================
class EncarVehiclesModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;

  const EncarVehiclesModule({super.key, required this.repo, required this.s});

  @override
  State<EncarVehiclesModule> createState() => _EncarVehiclesModuleState();
}

class _EncarVehiclesModuleState extends State<EncarVehiclesModule> {
  final _qCtrl = TextEditingController();
  String _brand = '';
  List<Map<String, dynamic>> _cars = const [];
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repo.searchEncarCatalog(
        q: _qCtrl.text,
        manufacturer: _brand,
        count: 24,
      );
      final raw = (data['results'] as List? ?? const []);
      if (mounted) {
        setState(() {
          _cars = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _total = int.tryParse((data['total'] ?? '0').toString()) ?? _cars.length;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleCuration(
    Map<String, dynamic> car, {
    bool? featured,
    bool? suggested,
    bool? hidden,
  }) async {
    await widget.repo.upsertCarCuration(
      externalCarId: car['id'].toString(),
      isFeatured: featured ?? (car['isFeatured'] == true),
      isSuggested: suggested ?? (car['isSuggested'] == true),
      isHidden: hidden ?? (car['isHidden'] == true),
      cachedTitle: car['title']?.toString(),
      cachedBrand: car['brand']?.toString(),
      cachedYear: int.tryParse((car['year'] ?? '').toString()),
      cachedPriceKrw: int.tryParse((car['priceKrw'] ?? '').toString()),
      cachedThumbnailUrl: car['thumbnailUrl']?.toString(),
    );
    _search();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final fmt = NumberFormat('#,##0');
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 300,
              child: TextField(
                controller: _qCtrl,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: s.t('بحث بالموديل أو الفئة...', 'Search model or trim...'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            DropdownButton<String>(
              value: _brand,
              items: [
                DropdownMenuItem(value: '', child: Text(s.t('كل الماركات', 'All Brands'))),
                for (final b in const ['Hyundai', 'Kia', 'Genesis', 'Toyota', 'Mercedes-Benz', 'BMW'])
                  DropdownMenuItem(value: b, child: Text(b)),
              ],
              onChanged: (v) {
                setState(() => _brand = v ?? '');
                _search();
              },
            ),
            FilledButton.icon(
              onPressed: _search,
              icon: const Icon(Icons.manage_search),
              label: Text(s.t('جلب من ENCAR', 'Fetch ENCAR')),
            ),
            Chip(
              label: Text(
                s.t('إجمالي الإعلانات الحية: ${fmt.format(_total)}', 'Live catalogue: ${fmt.format(_total)}'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: _cars.map((car) {
              final priceSar = car['priceSar'];
              final landedSar = car['estimatedLandedSar'];
              final thumb = car['thumbnailUrl']?.toString();
              return SizedBox(
                width: 330,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (thumb != null && thumb.isNotEmpty)
                        Image.network(
                          thumb,
                          height: 175,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 175,
                            child: Center(child: Icon(Icons.broken_image_outlined)),
                          ),
                        )
                      else
                        const SizedBox(
                          height: 175,
                          child: Center(child: Icon(Icons.directions_car, size: 42)),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (s.isAr ? (car['titleAr'] ?? car['title']) : car['title']).toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '#${car['id']} • ${car['year'] ?? '-'} • ${car['fuelType'] ?? '-'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              priceSar != null
                                  ? '${fmt.format(priceSar)} ${s.t('ر.س (سعر كوريا)', 'SAR (Korea)')}'
                                  : '-',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            if (landedSar != null)
                              Text(
                                '${s.t('واصل السعودية تقديرياً:', 'Est. Landed SA:')} ${fmt.format(landedSar)} ${s.t('ر.س', 'SAR')}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            const Divider(height: 20),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilterChip(
                                  selected: car['isFeatured'] == true,
                                  label: Text(s.t('مميزة', 'Featured')),
                                  onSelected: (v) => _toggleCuration(car, featured: v),
                                ),
                                FilterChip(
                                  selected: car['isSuggested'] == true,
                                  label: Text(s.t('مقترحة', 'Recommended')),
                                  onSelected: (v) => _toggleCuration(car, suggested: v),
                                ),
                                FilterChip(
                                  selected: car['isHidden'] == true,
                                  label: Text(s.t('مخفية', 'Hidden')),
                                  onSelected: (v) => _toggleCuration(car, hidden: v),
                                ),
                                IconButton(
                                  tooltip: 'ENCAR URL',
                                  icon: const Icon(Icons.open_in_new, size: 18),
                                  onPressed: () {
                                    final u = car['listingUrl']?.toString();
                                    if (u != null) launchUrl(Uri.parse(u));
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

// =============================================================================
// MODULE 4: FEATURED & CURATED VEHICLES
// =============================================================================
class FeaturedVehiclesModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;

  const FeaturedVehiclesModule({super.key, required this.repo, required this.s});

  @override
  State<FeaturedVehiclesModule> createState() => _FeaturedVehiclesModuleState();
}

class _FeaturedVehiclesModuleState extends State<FeaturedVehiclesModule> {
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await widget.repo.fetchCuratedVehicles();
      if (mounted) setState(() => _items = rows);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              s.t('إدارة السيارات المميزة والمقترحة والمخفية', 'Curated, Featured & Hidden Vehicles'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            FilledButton.tonalIcon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(s.t('تحديث', 'Refresh')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                DataColumn(label: Text(s.t('رقم الإعلان', 'Listing ID'))),
                DataColumn(label: Text(s.t('السيارة', 'Vehicle'))),
                DataColumn(label: Text(s.t('المشاهدات', 'Views'))),
                DataColumn(label: Text(s.t('مميزة', 'Featured'))),
                DataColumn(label: Text(s.t('مقترحة', 'Suggested'))),
                DataColumn(label: Text(s.t('مخفية', 'Hidden'))),
              ],
              rows: _items.map((r) {
                final id = r['external_car_id'].toString();
                final feat = r['is_featured'] == true;
                final sugg = r['is_suggested'] == true;
                final hid = r['is_hidden'] == true;
                return DataRow(
                  cells: [
                    DataCell(Text('#$id')),
                    DataCell(Text((r['cached_title'] ?? r['cached_brand'] ?? '-').toString())),
                    DataCell(Text('${r['view_count'] ?? 0}')),
                    DataCell(
                      Switch(
                        value: feat,
                        onChanged: (v) async {
                          await widget.repo.upsertCarCuration(
                            externalCarId: id,
                            isFeatured: v,
                            isSuggested: sugg,
                            isHidden: hid,
                          );
                          _load();
                        },
                      ),
                    ),
                    DataCell(
                      Switch(
                        value: sugg,
                        onChanged: (v) async {
                          await widget.repo.upsertCarCuration(
                            externalCarId: id,
                            isFeatured: feat,
                            isSuggested: v,
                            isHidden: hid,
                          );
                          _load();
                        },
                      ),
                    ),
                    DataCell(
                      Switch(
                        value: hid,
                        onChanged: (v) async {
                          await widget.repo.upsertCarCuration(
                            externalCarId: id,
                            isFeatured: feat,
                            isSuggested: sugg,
                            isHidden: v,
                          );
                          _load();
                        },
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// MODULE 5: LOCAL SAUDI SHOWROOM (CRUD + Supabase Storage Photo Upload)
// =============================================================================
class LocalShowroomModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;

  const LocalShowroomModule({super.key, required this.repo, required this.s});

  @override
  State<LocalShowroomModule> createState() => _LocalShowroomModuleState();
}

class _LocalShowroomModuleState extends State<LocalShowroomModule> {
  List<ShowroomVehicle> _cars = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await widget.repo.fetchShowroomVehicles();
      if (mounted) setState(() => _cars = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditor([ShowroomVehicle? existing]) async {
    final s = widget.s;
    final titleArCtrl = TextEditingController(text: existing?.titleAr ?? '');
    final titleEnCtrl = TextEditingController(text: existing?.titleEn ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? 'Hyundai');
    final modelCtrl = TextEditingController(text: existing?.model ?? '');
    final yearCtrl = TextEditingController(text: '${existing?.year ?? 2024}');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.priceSar.toStringAsFixed(0) : '',
    );
    final mileageCtrl = TextEditingController(text: '${existing?.mileageKm ?? 0}');
    final cityArCtrl = TextEditingController(text: existing?.cityAr ?? 'الرياض');
    final cityEnCtrl = TextEditingController(text: existing?.cityEn ?? 'Riyadh');
    final vinCtrl = TextEditingController(text: existing?.vin ?? '');
    final photoUrlCtrl = TextEditingController();
    String condition = existing?.condition ?? 'used';
    String availability = existing?.availability ?? 'available';
    bool isFeatured = existing?.isFeatured ?? false;
    final photos = List<String>.from(existing?.photos ?? const []);
    bool uploading = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? s.t('إضافة سيارة للمعرض السعودي المحلي', 'Add Local Saudi Showroom Car')
                    : s.t('تعديل سيارة المعرض', 'Edit Showroom Car'),
              ),
              content: SizedBox(
                width: 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleArCtrl,
                        decoration: InputDecoration(labelText: s.t('عنوان السيارة بالعربية', 'Arabic Title')),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: titleEnCtrl,
                        decoration: InputDecoration(labelText: s.t('العنوان بالإنجليزية', 'English Title')),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: brandCtrl,
                              decoration: InputDecoration(labelText: s.t('الماركة', 'Brand')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: modelCtrl,
                              decoration: InputDecoration(labelText: s.t('الموديل', 'Model')),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: yearCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: s.t('سنة الصنع', 'Year')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: s.t('السعر بالريال السعودي (SAR)', 'Price (SAR)')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: mileageCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: s.t('الممشى (كم)', 'Mileage (km)')),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: condition,
                              decoration: InputDecoration(labelText: s.t('حالة السيارة', 'Condition')),
                              items: [
                                DropdownMenuItem(value: 'used', child: Text(s.t('مستعملة', 'Used'))),
                                DropdownMenuItem(value: 'zero_km', child: Text(s.t('أصفار (0 كم)', 'Zero KM'))),
                                DropdownMenuItem(value: 'new', child: Text(s.t('جديدة', 'New'))),
                              ],
                              onChanged: (v) => setModal(() => condition = v ?? 'used'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: availability,
                              decoration: InputDecoration(labelText: s.t('التوفر', 'Availability')),
                              items: [
                                DropdownMenuItem(value: 'available', child: Text(s.t('متوفرة', 'Available'))),
                                DropdownMenuItem(value: 'reserved', child: Text(s.t('محجوزة', 'Reserved'))),
                                DropdownMenuItem(value: 'sold', child: Text(s.t('مباعة', 'Sold'))),
                              ],
                              onChanged: (v) => setModal(() => availability = v ?? 'available'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: cityArCtrl,
                              decoration: InputDecoration(labelText: s.t('المدينة (عربي)', 'City (AR)')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: cityEnCtrl,
                              decoration: InputDecoration(labelText: s.t('المدينة (إنجليزي)', 'City (EN)')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: vinCtrl,
                              decoration: const InputDecoration(labelText: 'VIN'),
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        value: isFeatured,
                        title: Text(s.t('تمييز في الصفحة الرئيسية', 'Feature on Home Screen')),
                        onChanged: (v) => setModal(() => isFeatured = v),
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: photoUrlCtrl,
                              decoration: InputDecoration(
                                labelText: s.t('إضافة رابط صورة مباشر أو رفع ملف', 'Photo URL or upload'),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_link),
                            onPressed: () {
                              if (photoUrlCtrl.text.trim().isNotEmpty) {
                                setModal(() {
                                  photos.add(photoUrlCtrl.text.trim());
                                  photoUrlCtrl.clear();
                                });
                              }
                            },
                          ),
                          FilledButton.tonalIcon(
                            onPressed: uploading
                                ? null
                                : () async {
                                    final picked = await FilePicker.platform.pickFiles(
                                      type: FileType.image,
                                      allowMultiple: true,
                                      withData: true,
                                    );
                                    if (picked == null) return;
                                    setModal(() => uploading = true);
                                    try {
                                      for (final f in picked.files) {
                                        if (f.bytes == null) continue;
                                        final ext = (f.extension ?? 'jpg').toLowerCase();
                                        final mime = ext == 'png'
                                            ? 'image/png'
                                            : ext == 'webp'
                                                ? 'image/webp'
                                                : 'image/jpeg';
                                        final url = await widget.repo.uploadStorageFile(
                                          bucket: 'showroom-photos',
                                          fileName: f.name,
                                          bytes: f.bytes!,
                                          contentType: mime,
                                        );
                                        photos.add(url);
                                      }
                                    } finally {
                                      setModal(() => uploading = false);
                                    }
                                  },
                            icon: uploading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.cloud_upload_outlined),
                            label: Text(s.t('رفع لـ Supabase', 'Upload')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: photos
                            .map(
                              (u) => Chip(
                                label: Text(u.split('/').last, overflow: TextOverflow.ellipsis),
                                onDeleted: () => setModal(() => photos.remove(u)),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(s.t('إلغاء', 'Cancel')),
                ),
                FilledButton(
                  onPressed: () async {
                    await widget.repo.saveShowroomVehicle(
                      {
                        'title_ar': titleArCtrl.text.trim(),
                        'title_en': titleEnCtrl.text.trim().isEmpty
                            ? titleArCtrl.text.trim()
                            : titleEnCtrl.text.trim(),
                        'brand': brandCtrl.text.trim(),
                        'model': modelCtrl.text.trim(),
                        'year': int.tryParse(yearCtrl.text.trim()) ?? 2024,
                        'condition': condition,
                        'availability': availability,
                        'price_sar': double.tryParse(priceCtrl.text.trim()) ?? 0,
                        'mileage_km': int.tryParse(mileageCtrl.text.trim()) ?? 0,
                        'city_ar': cityArCtrl.text.trim(),
                        'city_en': cityEnCtrl.text.trim(),
                        'vin': vinCtrl.text.trim().isEmpty ? null : vinCtrl.text.trim(),
                        'photos': photos,
                        'is_featured': isFeatured,
                      },
                      id: existing?.id,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: Text(s.t('حفظ السيارة', 'Save Vehicle')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final fmt = NumberFormat('#,##0');
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('المعرض السعودي المحلي 🇸🇦', 'Local Saudi Showroom 🇸🇦'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  s.t(
                    'سيارات جاهزة للتسليم الفوري داخل المملكة (منفصلة بوضوح عن إعلانات ENCAR كوريا)',
                    'Vehicles available locally in Saudi Arabia (clearly badged separately from ENCAR Korea)',
                  ),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: Text(s.t('إضافة سيارة للمعرض', 'Add Showroom Vehicle')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_cars.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(s.t('لا توجد سيارات مضافة في المعرض المحلي بعد.', 'No local showroom cars added yet.')),
              ),
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: _cars.map((car) {
              return SizedBox(
                width: 330,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (car.photos.isNotEmpty)
                        Image.network(
                          car.photos.first,
                          height: 170,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 170,
                            child: Center(child: Icon(Icons.storefront_outlined, size: 42)),
                          ),
                        )
                      else
                        const SizedBox(
                          height: 170,
                          child: Center(child: Icon(Icons.storefront_outlined, size: 42)),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isAr ? car.titleAr : car.titleEn,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${car.year} • ${s.isAr ? car.cityAr : car.cityEn} • ${car.condition.toUpperCase()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${fmt.format(car.priceSar)} ${s.t('ر.س', 'SAR')}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Chip(label: Text(car.availability.toUpperCase())),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _openEditor(car),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                      onPressed: () async {
                                        await widget.repo.deleteShowroomVehicle(car.id);
                                        _load();
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

// =============================================================================
// MODULE 6 & 7: SAVED SEARCHES & FAVORITES ANALYTICS
// =============================================================================
class SavedSearchesAndFavoritesModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final bool showFavoritesAnalytics;

  const SavedSearchesAndFavoritesModule({
    super.key,
    required this.repo,
    required this.s,
    required this.showFavoritesAnalytics,
  });

  @override
  State<SavedSearchesAndFavoritesModule> createState() =>
      _SavedSearchesAndFavoritesModuleState();
}

class _SavedSearchesAndFavoritesModuleState extends State<SavedSearchesAndFavoritesModule> {
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SavedSearchesAndFavoritesModule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showFavoritesAnalytics != widget.showFavoritesAnalytics) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = widget.showFavoritesAnalytics
          ? await widget.repo.fetchFavoritesAnalytics()
          : await widget.repo.fetchSavedSearches();
      if (mounted) setState(() => _items = rows);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final fmt = NumberFormat('#,##0');
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          widget.showFavoritesAnalytics
              ? s.t('تحليلات السيارات الأكثر تفضيلاً لدى العملاء', 'Customer Favorites Demand Analytics')
              : s.t('عمليات البحث المحفوظة والتنبيهات الذكية', 'Customer Saved Searches & Smart Alerts'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Card(
          child: _items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(s.t('لا توجد سجلات حالياً.', 'No records found yet.'))),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: widget.showFavoritesAnalytics
                      ? DataTable(
                          columns: [
                            DataColumn(label: Text(s.t('رقم الإعلان', 'Car ID'))),
                            DataColumn(label: Text(s.t('السيارة', 'Vehicle'))),
                            DataColumn(label: Text(s.t('الماركة', 'Brand'))),
                            DataColumn(label: Text(s.t('السعر (ر.س)', 'Price (SAR)'))),
                            DataColumn(label: Text(s.t('عدد التفضيلات', 'Favorites Count'))),
                          ],
                          rows: _items
                              .map(
                                (r) => DataRow(
                                  cells: [
                                    DataCell(Text('#${r['external_car_id']}')),
                                    DataCell(Text(r['title'].toString())),
                                    DataCell(Text(r['brand'].toString())),
                                    DataCell(
                                      Text(
                                        r['price_sar'] != null
                                            ? '${fmt.format(num.tryParse(r['price_sar'].toString()) ?? 0)} ر.س'
                                            : '-',
                                      ),
                                    ),
                                    DataCell(Chip(label: Text('${r['count']} ❤️'))),
                                  ],
                                ),
                              )
                              .toList(),
                        )
                      : DataTable(
                          columns: [
                            DataColumn(label: Text(s.t('عنوان البحث', 'Search Title'))),
                            DataColumn(label: Text(s.t('الماركة / الموديل', 'Brand / Model'))),
                            DataColumn(label: Text(s.t('السنوات', 'Years'))),
                            DataColumn(label: Text(s.t('النطاق السعري (ر.س)', 'Budget (SAR)'))),
                            DataColumn(label: Text(s.t('تنبيهات FCM', 'Push Alert'))),
                          ],
                          rows: _items
                              .map(
                                (r) => DataRow(
                                  cells: [
                                    DataCell(Text((r['title'] ?? '').toString())),
                                    DataCell(Text('${r['manufacturer'] ?? '*'} ${r['model'] ?? ''}')),
                                    DataCell(Text('${r['year_from'] ?? '*'} - ${r['year_to'] ?? '*'}')),
                                    DataCell(
                                      Text(
                                        '${r['min_price_sar'] ?? 0} - ${r['max_price_sar'] ?? '∞'} SAR',
                                      ),
                                    ),
                                    DataCell(
                                      Icon(
                                        r['notify_push'] == true
                                            ? Icons.notifications_active_rounded
                                            : Icons.notifications_off_outlined,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                ),
        ),
      ],
    );
  }
}

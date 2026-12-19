import 'package:flutter/material.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../domain/entities/car_entity.dart';

class FiltersSheet extends StatefulWidget {
  final CarFilter initial;
  const FiltersSheet({super.key, required this.initial});

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  static const _brands = ['Hyundai', 'Kia', 'Genesis', 'Mercedes-Benz', 'BMW', 'Audi', 'Toyota', 'Lexus', 'Land Rover', 'Porsche', 'Volkswagen', 'KG Mobility'];
  static const _fuels = ['gasoline', 'diesel', 'hybrid', 'electric', 'lpg'];
  static const _trans = ['automatic', 'manual'];
  static const _bodies = ['SUV', 'Sedan', 'Hatchback', 'Coupe', 'MPV', 'Pickup'];
  static const _colors = ['White', 'Black', 'Silver', 'Gray', 'Blue', 'Red'];
  static const _drives = ['FWD', 'RWD', 'AWD', '4WD'];

  String? _brand, _fuel, _transmission, _bodyType, _color, _drivetrain, _condition;
  int? _seats;
  String _sort = 'newest';
  late final TextEditingController _model = TextEditingController(text: widget.initial.model ?? '');
  late final TextEditingController _yearFrom = TextEditingController(text: widget.initial.yearFrom?.toString() ?? '');
  late final TextEditingController _yearTo = TextEditingController(text: widget.initial.yearTo?.toString() ?? '');
  late final TextEditingController _priceFrom = TextEditingController(text: widget.initial.priceFromEur?.toInt().toString() ?? '');
  late final TextEditingController _priceTo = TextEditingController(text: widget.initial.priceToEur?.toInt().toString() ?? '');
  late final TextEditingController _mileageTo = TextEditingController(text: widget.initial.mileageTo?.toString() ?? '');
  late final TextEditingController _ccFrom = TextEditingController(text: widget.initial.engineCcFrom?.toString() ?? '');
  late final TextEditingController _ccTo = TextEditingController(text: widget.initial.engineCcTo?.toString() ?? '');

  @override
  void initState() {
    super.initState();
    _brand = widget.initial.manufacturer;
    _fuel = widget.initial.fuel;
    _transmission = widget.initial.transmission;
    _bodyType = widget.initial.bodyType;
    _color = widget.initial.color;
    _drivetrain = widget.initial.drivetrain;
    _condition = widget.initial.condition;
    _seats = widget.initial.seats;
    _sort = widget.initial.sort;
  }

  @override
  void dispose() {
    for (final c in [_model, _yearFrom, _yearTo, _priceFrom, _priceTo, _mileageTo, _ccFrom, _ccTo]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.filters, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                TextButton(
                  onPressed: () => Navigator.pop(context, const CarFilter()),
                  child: Text(l10n.reset),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                _dropdown(l10n.sort, _sort, {
                  'newest': l10n.isAr ? 'الأحدث إضافة' : 'Newest',
                  'oldest': l10n.isAr ? 'الأقدم إضافة' : 'Oldest',
                  'priceAsc': l10n.isAr ? 'الأقل سعراً' : 'Lowest Price',
                  'priceDesc': l10n.isAr ? 'الأعلى سعراً' : 'Highest Price',
                  'mileageAsc': l10n.isAr ? 'أقل مسافة مقطوعة' : 'Lowest Mileage',
                  'yearDesc': l10n.isAr ? 'سنة الصنع (الأحدث)' : 'Year (Newest)',
                }, (v) => setState(() => _sort = v ?? 'newest')),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.isAr ? 'الشركة المصنعة' : 'Brand', _brand, _brands, (v) => setState(() => _brand = v)),
                const SizedBox(height: 12),
                TextField(controller: _model, decoration: InputDecoration(labelText: l10n.isAr ? 'الموديل' : 'Model')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _yearFrom, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${l10n.year} ${l10n.isAr ? "من" : "From"}'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _yearTo, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${l10n.year} ${l10n.isAr ? "إلى" : "To"}'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _priceFrom, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.isAr ? 'أقل سعر (EUR)' : 'Min Price (EUR)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _priceTo, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.isAr ? 'أعلى سعر (EUR)' : 'Max Price (EUR)'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: _mileageTo, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.isAr ? 'أقصى مسافة (كم)' : 'Max Mileage (km)')),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.fuel, _fuel, _fuels, (v) => setState(() => _fuel = v)),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.transmission, _transmission, _trans, (v) => setState(() => _transmission = v)),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.bodyType, _bodyType, _bodies, (v) => setState(() => _bodyType = v)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _ccFrom, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.isAr ? 'سعة المحرك من (cc)' : 'Engine cc From'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _ccTo, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.isAr ? 'سعة المحرك إلى (cc)' : 'Engine cc To'))),
                  ],
                ),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.color, _color, _colors, (v) => setState(() => _color = v)),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.drivetrain, _drivetrain, _drives, (v) => setState(() => _drivetrain = v)),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _seats,
                  decoration: InputDecoration(labelText: l10n.seats),
                  items: const [
                    DropdownMenuItem<int?>(value: null, child: Text('—')),
                    DropdownMenuItem<int?>(value: 2, child: Text('2')),
                    DropdownMenuItem<int?>(value: 5, child: Text('5')),
                    DropdownMenuItem<int?>(value: 7, child: Text('7')),
                    DropdownMenuItem<int?>(value: 9, child: Text('9')),
                    DropdownMenuItem<int?>(value: 10, child: Text('10+')),
                  ],
                  onChanged: (v) => setState(() => _seats = v),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: Text(l10n.isAr ? 'بدون حوادث فقط (إن توفر في التقرير)' : 'Accident-free only (when available)'),
                  value: _condition == 'accident_free',
                  onChanged: (v) => setState(() => _condition = v ? 'accident_free' : null),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    CarFilter(
                      q: widget.initial.q,
                      manufacturer: _brand,
                      model: _model.text.trim().isEmpty ? null : _model.text.trim(),
                      yearFrom: int.tryParse(_yearFrom.text),
                      yearTo: int.tryParse(_yearTo.text),
                      priceFromEur: double.tryParse(_priceFrom.text),
                      priceToEur: double.tryParse(_priceTo.text),
                      mileageTo: int.tryParse(_mileageTo.text),
                      fuel: _fuel,
                      transmission: _transmission,
                      bodyType: _bodyType,
                      engineCcFrom: int.tryParse(_ccFrom.text),
                      engineCcTo: int.tryParse(_ccTo.text),
                      color: _color,
                      drivetrain: _drivetrain,
                      condition: _condition,
                      seats: _seats,
                      sort: _sort,
                    ),
                  );
                },
                child: Text(l10n.applyFilters),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown(String label, String value, Map<String, String> items, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _simpleDropdown(String label, String? value, List<String> items, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('—')),
        ...items.map((e) => DropdownMenuItem<String?>(value: e, child: Text(e))),
      ],
      onChanged: onChanged,
    );
  }
}

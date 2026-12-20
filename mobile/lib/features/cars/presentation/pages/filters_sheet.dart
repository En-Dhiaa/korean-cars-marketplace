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
  static const _brands = [
    'Hyundai',
    'Kia',
    'Genesis',
    'Mercedes-Benz',
    'BMW',
    'Audi',
    'Toyota',
    'Lexus',
    'Land Rover',
    'Porsche',
    'Volkswagen',
    'KG Mobility',
  ];
  static const _fuels = ['gasoline', 'diesel', 'hybrid', 'electric', 'lpg'];
  static const _trans = ['automatic', 'manual'];
  static const _bodies = ['SUV', 'Sedan', 'Hatchback', 'Coupe', 'MPV', 'Pickup'];
  static const _colors = ['White', 'Black', 'Silver', 'Gray', 'Blue', 'Red', 'Brown', 'Beige'];
  static const _drives = ['FWD', 'RWD', 'AWD', '4WD'];

  String? _brand, _fuel, _transmission, _bodyType, _color, _interiorColor, _drivetrain, _condition;
  int? _seats;
  String _sort = 'newest';
  late final TextEditingController _model =
      TextEditingController(text: widget.initial.model ?? '');
  late final TextEditingController _yearFrom =
      TextEditingController(text: widget.initial.yearFrom?.toString() ?? '');
  late final TextEditingController _yearTo =
      TextEditingController(text: widget.initial.yearTo?.toString() ?? '');
  late final TextEditingController _priceFromSar =
      TextEditingController(text: widget.initial.priceFromSar?.toInt().toString() ?? '');
  late final TextEditingController _priceToSar =
      TextEditingController(text: widget.initial.priceToSar?.toInt().toString() ?? '');
  late final TextEditingController _mileageTo =
      TextEditingController(text: widget.initial.mileageTo?.toString() ?? '');
  late final TextEditingController _ccFrom =
      TextEditingController(text: widget.initial.engineCcFrom?.toString() ?? '');
  late final TextEditingController _ccTo =
      TextEditingController(text: widget.initial.engineCcTo?.toString() ?? '');

  @override
  void initState() {
    super.initState();
    _brand = widget.initial.manufacturer;
    _fuel = widget.initial.fuel;
    _transmission = widget.initial.transmission;
    _bodyType = widget.initial.bodyType;
    _color = widget.initial.color;
    _interiorColor = widget.initial.interiorColor;
    _drivetrain = widget.initial.drivetrain;
    _condition = widget.initial.condition;
    _seats = widget.initial.seats;
    _sort = widget.initial.sort;
  }

  @override
  void dispose() {
    for (final c in [
      _model,
      _yearFrom,
      _yearTo,
      _priceFromSar,
      _priceToSar,
      _mileageTo,
      _ccFrom,
      _ccTo,
    ]) {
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
                Text(
                  l10n.filters,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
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
                _dropdown(
                  l10n.sort,
                  _sort,
                  {
                    'newest': l10n.isAr ? 'الأحدث إضافة' : 'Newest',
                    'oldest': l10n.isAr ? 'الأقدم إضافة' : 'Oldest',
                    'priceAsc': l10n.isAr ? 'الأقل سعراً (ر.س)' : 'Lowest Price (SAR)',
                    'priceDesc': l10n.isAr ? 'الأعلى سعراً (ر.س)' : 'Highest Price (SAR)',
                    'mileageAsc': l10n.isAr ? 'أقل ممشى (كم)' : 'Lowest Mileage',
                    'yearDesc': l10n.isAr ? 'سنة الصنع (الأحدث)' : 'Year (Newest)',
                  },
                  (v) => setState(() => _sort = v ?? 'newest'),
                ),
                const SizedBox(height: 12),
                _simpleDropdown(
                  l10n.isAr ? 'الشركة المصنعة' : 'Manufacturer',
                  _brand,
                  _brands,
                  (v) => setState(() => _brand = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _model,
                  decoration: InputDecoration(
                    labelText: l10n.isAr ? 'الموديل (مثال: Sonata, Palisade)' : 'Model',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _yearFrom,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: '${l10n.year} ${l10n.isAr ? "من" : "From"}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _yearTo,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: '${l10n.year} ${l10n.isAr ? "إلى" : "To"}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceFromSar,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.isAr ? 'أقل سعر (ر.س SAR)' : 'Min Price (SAR)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _priceToSar,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.isAr ? 'أعلى سعر (ر.س SAR)' : 'Max Price (SAR)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _mileageTo,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.isAr ? 'أقصى ممشى (كم)' : 'Max Mileage (km)',
                  ),
                ),
                const SizedBox(height: 12),
                _simpleDropdown(l10n.fuel, _fuel, _fuels, (v) => setState(() => _fuel = v)),
                const SizedBox(height: 12),
                _simpleDropdown(
                  l10n.transmission,
                  _transmission,
                  _trans,
                  (v) => setState(() => _transmission = v),
                ),
                const SizedBox(height: 12),
                _simpleDropdown(
                  l10n.bodyType,
                  _bodyType,
                  _bodies,
                  (v) => setState(() => _bodyType = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ccFrom,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.isAr ? 'سعة المحرك من (cc)' : 'Engine cc From',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _ccTo,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.isAr ? 'سعة المحرك إلى (cc)' : 'Engine cc To',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _simpleDropdown(
                        l10n.color,
                        _color,
                        _colors,
                        (v) => setState(() => _color = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _simpleDropdown(
                        l10n.interiorColor,
                        _interiorColor,
                        _colors,
                        (v) => setState(() => _interiorColor = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _simpleDropdown(
                  l10n.drivetrain,
                  _drivetrain,
                  _drives,
                  (v) => setState(() => _drivetrain = v),
                ),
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
                  ],
                  onChanged: (v) => setState(() => _seats = v),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: Text(
                    l10n.isAr
                        ? 'بدون حوادث فقط (حسب تقرير الفحص)'
                        : 'Accident-free only (per inspection)',
                  ),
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
                      priceFromSar: double.tryParse(_priceFromSar.text),
                      priceToSar: double.tryParse(_priceToSar.text),
                      mileageTo: int.tryParse(_mileageTo.text),
                      fuel: _fuel,
                      transmission: _transmission,
                      bodyType: _bodyType,
                      engineCcFrom: int.tryParse(_ccFrom.text),
                      engineCcTo: int.tryParse(_ccTo.text),
                      color: _color,
                      interiorColor: _interiorColor,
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

  Widget _dropdown(
    String label,
    String value,
    Map<String, String> items,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _simpleDropdown(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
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

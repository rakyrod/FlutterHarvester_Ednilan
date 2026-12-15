import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/harvester.dart';
import '../../providers/session_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';

/// Upload a new harvester, or edit one when [existing] is given.
class HarvesterFormScreen extends StatefulWidget {
  final Harvester? existing;
  const HarvesterFormScreen({super.key, this.existing});

  @override
  State<HarvesterFormScreen> createState() => _HarvesterFormScreenState();
}

class _HarvesterFormScreenState extends State<HarvesterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _rate;
  late final TextEditingController _description;
  late bool _operatorIncluded;
  String? _municipality;
  String? _barangay;

  XFile? _pickedFile;
  Uint8List? _pickedBytes;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final h = widget.existing;
    _name = TextEditingController(text: h?.name ?? '');
    _rate = TextEditingController(
        text: h == null
            ? ''
            : (h.ratePerHectare == h.ratePerHectare.roundToDouble()
                ? h.ratePerHectare.toInt().toString()
                : h.ratePerHectare.toString()));
    _description = TextEditingController(text: h?.description ?? '');
    _operatorIncluded = h?.operatorIncluded ?? true;
    _municipality = h?.municipality;
    _barangay = h?.barangay;
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      // Smaller photos load faster for farmers with weak signal.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _pickedFile = file;
        _pickedBytes = bytes;
      });
    } catch (e) {
      if (mounted) showSnack(context, 'Could not open photos: $e', error: true);
    }
  }

  void _choosePhotoSource() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Take a photo'),
            onTap: () {
              Navigator.pop(c);
              _pickPhoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choose from gallery'),
            onTap: () {
              Navigator.pop(c);
              _pickPhoto(ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEdit && _pickedFile == null) {
      showSnack(context, 'Please add a photo of the harvester.', error: true);
      return;
    }
    final user = context.read<SessionProvider>().user!;
    setState(() => _saving = true);
    try {
      var photoUrl = widget.existing?.photoUrl ?? '';
      if (_pickedFile != null) {
        photoUrl = await CloudinaryService.uploadImage(_pickedFile!);
      }
      final data = <String, dynamic>{
        'ownerId': user.uid,
        'ownerName': user.fullName,
        'ownerMobile': user.mobile,
        'name': _name.text.trim(),
        'ratePerHectare': double.parse(_rate.text.trim()),
        'operatorIncluded': _operatorIncluded,
        'municipality': _municipality,
        'barangay': _barangay,
        'description': _description.text.trim(),
        'photoUrl': photoUrl,
      };
      if (_isEdit) {
        await Db.updateHarvester(widget.existing!.id, data);
      } else {
        await Db.addHarvester(data);
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
          content: Text(_isEdit ? 'Harvester updated.' : 'Harvester posted. Farmers can now rent it.')));
    } catch (e) {
      if (mounted) {
        showSnack(context, errorText(e), error: true);
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context,
        title: 'Remove harvester',
        message: 'Remove ${widget.existing!.name} from GoHarvest? Farmers will no longer see it. '
            'Existing rentals are kept.',
        confirmLabel: 'Remove');
    if (!ok) return;
    try {
      await Db.deleteHarvester(widget.existing!.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget photo;
    if (_pickedBytes != null) {
      photo = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(_pickedBytes!, height: 180, width: double.infinity, fit: BoxFit.cover),
      );
    } else {
      photo = PhotoBox(url: widget.existing?.photoUrl ?? '', height: 180);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit harvester' : 'Upload harvester'),
        actions: [
          if (_isEdit)
            IconButton(
                tooltip: 'Remove', onPressed: _saving ? null : _delete, icon: const Icon(Icons.delete)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GestureDetector(onTap: _choosePhotoSource, child: photo),
            TextButton.icon(
              onPressed: _choosePhotoSource,
              icon: const Icon(Icons.add_a_photo),
              label: Text(_pickedBytes == null && !_isEdit ? 'Add photo' : 'Change photo'),
            ),
            if (!CloudinaryService.isConfigured)
              const Text(
                'Cloudinary is not set up yet. Add your cloud name and upload preset in lib/config.dart.',
                style: TextStyle(color: Colors.red),
              ),
            const FieldLabel('Harvester name'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Kubota DC-70 Combine'),
              validator: Validators.requiredField('Harvester name'),
            ),
            const FieldLabel('Rate per hectare (₱)'),
            TextFormField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'e.g. 3500', prefixText: '₱ '),
              validator: Validators.positiveNumber('Rate'),
              onChanged: (_) => setState(() {}),
            ),
            if ((double.tryParse(_rate.text) ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Farmers will see ${peso(double.parse(_rate.text))} / hectare',
                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Operator included'),
              subtitle: const Text('Your operator drives the harvester for the farmer'),
              value: _operatorIncluded,
              onChanged: (v) => setState(() => _operatorIncluded = v),
            ),
            LocationFields(
              municipality: _municipality,
              barangay: _barangay,
              onMunicipalityChanged: (v) => setState(() {
                _municipality = v;
                _barangay = null;
              }),
              onBarangayChanged: (v) => setState(() => _barangay = v),
            ),
            const FieldLabel('Description (optional)'),
            TextFormField(
              controller: _description,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                  hintText: 'e.g. Good for wet fields, can harvest about 3 ha a day'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEdit ? 'Save changes' : 'Post harvester'),
            ),
          ],
        ),
      ),
    );
  }
}

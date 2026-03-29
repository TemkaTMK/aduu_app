import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';

class AddHorsePage extends StatefulWidget {
  final String horseType;

  const AddHorsePage({
    super.key,
    required this.horseType,
  });

  @override
  State<AddHorsePage> createState() => _AddHorsePageState();
}

class _AddHorsePageState extends State<AddHorsePage> {
  final _formKey = GlobalKey<FormState>();

  final horseIdController = TextEditingController();
  final nameController = TextEditingController();
  final colorController = TextEditingController();
  final markController = TextEditingController();
  final descriptionController = TextEditingController();
  final ageController = TextEditingController();
  final percentController = TextEditingController();
  final achievementInputController = TextEditingController();
  final fatherIdController = TextEditingController();
  final motherIdController = TextEditingController();

  final List<String> breedOptions = ['Монгол', 'Араб', 'Англи', 'Эрлийз'];
  final List<TextEditingController> achievementControllers = [];

  String? selectedBreed;
  late String type;
  bool isSaving = false;
  bool isLoadingId = true;
  File? selectedImage;

  @override
  void initState() {
    super.initState();
    type = widget.horseType;
    previewNextHorseId();
    if (type == 'Азарга') ageController.text = '4';
  }

  @override
  void dispose() {
    for (final controller in [
      horseIdController,
      nameController,
      colorController,
      markController,
      descriptionController,
      ageController,
      percentController,
      achievementInputController,
      fatherIdController,
      motherIdController,
    ]) {
      controller.dispose();
    }
    for (final c in achievementControllers) {
      c.dispose();
    }
    super.dispose();
  }

  String getTypePrefix(String horseType) {
    switch (horseType) {
      case 'Азарга':
        return 'A';
      case 'Гүү':
        return 'G';
      case 'Морь':
        return 'M';
      case 'Даага':
        return 'D';
      case 'Унага':
        return 'U';
      default:
        return 'H';
    }
  }

  String getCounterDocId(String horseType) {
    switch (horseType) {
      case 'Азарга':
        return 'stallion';
      case 'Гүү':
        return 'mare';
      case 'Морь':
        return 'horse';
      case 'Даага':
        return 'colt';
      case 'Унага':
        return 'foal';
      default:
        return 'general';
    }
  }

  Future<void> previewNextHorseId() async {
    try {
      setState(() => isLoadingId = true);
      final doc = await FirebaseFirestore.instance
          .collection('counters')
          .doc(getCounterDocId(type))
          .get();

      final lastNumber = (doc.data()?['lastNumber'] ?? 0) as int;
      horseIdController.text =
          '${getTypePrefix(type)}-${(lastNumber + 1).toString().padLeft(4, '0')}';
    } catch (_) {
      horseIdController.text = '${getTypePrefix(type)}-0001';
    } finally {
      if (mounted) setState(() => isLoadingId = false);
    }
  }

  Future<String> generateUniqueHorseId() async {
    final db = FirebaseFirestore.instance;
    final counterRef = db.collection('counters').doc(getCounterDocId(type));
    final prefix = getTypePrefix(type);

    return db.runTransaction((transaction) async {
      final snapshot = await transaction.get(counterRef);
      final lastNumber =
          snapshot.exists ? ((snapshot.data()?['lastNumber'] ?? 0) as int) : 0;
      final nextNumber = lastNumber + 1;

      transaction.set(
        counterRef,
        {
          'lastNumber': nextNumber,
          'type': type,
          'prefix': prefix,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return '$prefix-${nextNumber.toString().padLeft(4, '0')}';
    });
  }

  Future<void> pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      final path = result?.files.single.path;
      if (path == null) return;

      setState(() => selectedImage = File(path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Зураг сонгоход алдаа гарлаа: $e')),
      );
    }
  }

  Future<CloudinaryUploadResult?> uploadImage(String uid, String horseId) async {
    if (selectedImage == null) return null;

    final result = await CloudinaryService.uploadHorseImage(
      file: selectedImage!,
      uid: uid,
      horseId: horseId,
    );

    return result;
  }

  Future<void> saveHorse() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      setState(() => isSaving = true);

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Хэрэглэгч нэвтрээгүй байна.');

      final uniqueHorseId = await generateUniqueHorseId();
      debugPrint('uniqueHorseId: $uniqueHorseId');

      final uploadResult = await uploadImage(uid, uniqueHorseId);
      debugPrint('imageUrl: ${uploadResult?.secureUrl}');
      debugPrint('publicId: ${uploadResult?.publicId}');

      await FirebaseFirestore.instance.collection('horses').doc(uniqueHorseId).set({
  'horseId': uniqueHorseId,
  'name': nameController.text.trim(),
  'color': colorController.text.trim(),
  'mark': markController.text.trim(),
  'description': descriptionController.text.trim(),
  'type': type,
  'age': int.tryParse(ageController.text.trim()) ?? 0,
  'breed': selectedBreed ?? '',
  'percent': int.tryParse(percentController.text.trim()) ?? 0,
  'fatherId': fatherIdController.text.trim(),
  'motherId': motherIdController.text.trim(),
  'imageUrl': uploadResult?.secureUrl ?? '',
  'imagePublicId': uploadResult?.publicId ?? '',
  'imageAssetId': uploadResult?.assetId ?? '',
  'imageVersion': uploadResult?.version ?? 0,
  'achievements': achievementControllers
      .map((e) => e.text.trim())
      .where((e) => e.isNotEmpty)
      .toList(),
  'owner': uid,
  'createdAt': Timestamp.now(),
  'updatedAt': Timestamp.now(),
});

      debugPrint('Firestore save success');

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e, st) {
      debugPrint('SAVE HORSE ERROR: $e');
      debugPrintStack(stackTrace: st);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Хадгалах үед алдаа гарлаа: $e')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void addAchievementFromInput() {
    final text = achievementInputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      achievementControllers.add(TextEditingController(text: text));
      achievementInputController.clear();
    });
  }

  void removeAchievementAt(int index) {
    if (index < 0 || index >= achievementControllers.length) return;

    setState(() {
      achievementControllers[index].dispose();
      achievementControllers.removeAt(index);
    });
  }

  InputDecoration boxDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
    );
  }

  Widget buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Зураг', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        InkWell(
          onTap: pickImage,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            height: 180,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(18),
            ),
            child: selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      selectedImage!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.add_photo_alternate_outlined, size: 38),
                      SizedBox(height: 8),
                      Text('Зураг оруулах'),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget buildAchievementsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Амжилт', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: achievementInputController,
                maxLines: 2,
                decoration: boxDecoration(
                  'Амжилт бичих',
                  hint: 'Ж. Аймаг/сумын наадамд түрүүлсэн',
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: addAchievementFromInput,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Нэмэх'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (achievementControllers.isEmpty)
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Одоогоор амжилт нэмэгдээгүй.',
              style: TextStyle(color: Colors.grey),
            ),
          )
        else
          Column(
            children: List.generate(achievementControllers.length, (index) {
              final text = achievementControllers[index].text.trim();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(text.isEmpty ? '-' : text)),
                    IconButton(
                      onPressed: () => removeAchievementAt(index),
                      icon: const Icon(Icons.close),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              );
            }),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStallion = type == 'Азарга';

    return Scaffold(
      appBar: AppBar(title: Text('$type нэмэх')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: horseIdController,
                readOnly: true,
                decoration: boxDecoration(
                  'ID',
                  hint: isLoadingId ? 'Уншиж байна...' : null,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: nameController,
                decoration: boxDecoration('Нэр'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Нэр оруулна уу' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: selectedBreed,
                items: breedOptions
                    .map((e) => DropdownMenuItem<String>(
                          value: e,
                          child: Text(e),
                        ))
                    .toList(),
                decoration: boxDecoration('Үүлдэр'),
                onChanged: (v) => setState(() => selectedBreed = v),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Үүлдэр сонгоно уу' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: percentController,
                keyboardType: TextInputType.number,
                decoration: boxDecoration('Үүлдэр %', hint: '0-100'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null) return '0-100 хооронд тоо оруулна уу';
                  if (n < 0 || n > 100) return '0-100 хооронд байна';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: ageController,
                keyboardType: TextInputType.number,
                decoration: boxDecoration('Нас', hint: isStallion ? '4-20' : 'Нас'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null) return 'Нас оруулна уу';
                  if (isStallion && (n < 4 || n > 20)) {
                    return 'Азарганы нас 4-20 байна';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: colorController,
                decoration: boxDecoration('Зүс'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: markController,
                decoration: boxDecoration('Тамга'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: fatherIdController,
                decoration: boxDecoration('Эцгийн ID'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: motherIdController,
                decoration: boxDecoration('Эхийн ID'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: descriptionController,
                maxLines: 3,
                decoration: boxDecoration('Тайлбар'),
              ),
              const SizedBox(height: 18),
              buildImagePicker(),
              const SizedBox(height: 18),
              buildAchievementsSection(),
              const SizedBox(height: 22),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: isSaving ? null : saveHorse,
                  child: Text(isSaving ? 'Хадгалж байна...' : 'Хадгалах'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../utils/storage_helper.dart';

class EditHorsePage extends StatefulWidget {
  final String horseDocId;

  const EditHorsePage({
    super.key,
    required this.horseDocId,
  });

  @override
  State<EditHorsePage> createState() => _EditHorsePageState();
}

class _EditHorsePageState extends State<EditHorsePage> {
  final _formKey = GlobalKey<FormState>();

  final horseIdController = TextEditingController();
  final nameController = TextEditingController();
  final colorController = TextEditingController();
  final ageController = TextEditingController();
  final markController = TextEditingController();
  final descriptionController = TextEditingController();
  final percentController = TextEditingController();
  final achievementInputController = TextEditingController();
  final fatherIdController = TextEditingController();
  final motherIdController = TextEditingController();

  final List<String> breedOptions = ['Монгол', 'Араб', 'Англи', 'Эрлийз'];
  final List<TextEditingController> achievementControllers = [];

  String? selectedBreed;
  String currentImageUrl = '';
  String horseType = '';
  File? selectedImage;
  bool removeCurrentImage = false;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadHorse();
  }

  @override
  void dispose() {
    for (final controller in [
      horseIdController,
      nameController,
      colorController,
      ageController,
      markController,
      descriptionController,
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

  InputDecoration boxDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
    );
  }

  Future<void> loadHorse() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('horses').doc(widget.horseDocId).get();
      if (!doc.exists) throw Exception('Адуу олдсонгүй');
      final data = doc.data()!;

      horseIdController.text = (data['horseId'] ?? '').toString();
      nameController.text = (data['name'] ?? '').toString();
      colorController.text = (data['color'] ?? '').toString();
      ageController.text = (data['age'] ?? '').toString();
      markController.text = (data['mark'] ?? '').toString();
      descriptionController.text = (data['description'] ?? '').toString();
      percentController.text = (data['percent'] ?? '').toString();
      fatherIdController.text = (data['fatherId'] ?? '').toString();
      motherIdController.text = (data['motherId'] ?? '').toString();
      horseType = (data['type'] ?? '').toString();
      selectedBreed = (data['breed'] ?? '').toString().isEmpty ? null : (data['breed'] ?? '').toString();
      currentImageUrl = (data['imageUrl'] ?? '').toString();
      removeCurrentImage = false;

      for (final c in achievementControllers) {
        c.dispose();
      }
      achievementControllers.clear();
      for (final item in (data['achievements'] ?? []) as List) {
        achievementControllers.add(TextEditingController(text: item.toString()));
      }

      if (mounted) setState(() => isLoading = false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Өгөгдөл ачаалахад алдаа гарлаа: $e')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false);
      final path = result?.files.single.path;
      if (path == null) return;
      setState(() {
        selectedImage = File(path);
        removeCurrentImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Зураг сонгоход алдаа гарлаа: $e')),
      );
    }
  }

  Future<String?> uploadImage() async {
    if (selectedImage == null) return currentImageUrl;
    final horseId = horseIdController.text.trim();
    if (horseId.isEmpty) return currentImageUrl;
    final ext = selectedImage!.path.split('.').last.toLowerCase();
    final safeExt = ext.isEmpty ? 'jpg' : ext;
    final ref = FirebaseStorage.instance.ref().child('horses').child('edited').child('$horseId.$safeExt');
    await ref.putFile(selectedImage!);
    return ref.getDownloadURL();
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

  Future<void> saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      setState(() => isSaving = true);
      final oldImageUrl = currentImageUrl;
      String? imageUrl = currentImageUrl;

      if (removeCurrentImage && currentImageUrl.isNotEmpty) {
        imageUrl = '';
      }

      if (selectedImage != null) {
        imageUrl = await uploadImage();
      }

      await FirebaseFirestore.instance.collection('horses').doc(widget.horseDocId).update({
        'name': nameController.text.trim(),
        'color': colorController.text.trim(),
        'age': int.tryParse(ageController.text.trim()) ?? 0,
        'mark': markController.text.trim(),
        'breed': selectedBreed ?? '',
        'percent': int.tryParse(percentController.text.trim()) ?? 0,
        'description': descriptionController.text.trim(),
        'fatherId': fatherIdController.text.trim(),
        'motherId': motherIdController.text.trim(),
        'imageUrl': imageUrl ?? '',
        'achievements': achievementControllers.map((e) => e.text.trim()).where((e) => e.isNotEmpty).toList(),
        'updatedAt': Timestamp.now(),
      });

      final imageChanged = selectedImage != null && oldImageUrl.isNotEmpty && oldImageUrl != imageUrl;
      final imageRemoved = removeCurrentImage && oldImageUrl.isNotEmpty;
      if (imageChanged || imageRemoved) {
        await StorageHelper.safeDeleteImage(oldImageUrl);
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Мэдээлэл амжилттай шинэчлэгдлээ')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Хадгалах үед алдаа гарлаа: $e')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Widget buildImagePicker() {
    final hasLocal = selectedImage != null;
    final hasNetwork = currentImageUrl.isNotEmpty && !removeCurrentImage;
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
            child: hasLocal
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(selectedImage!, fit: BoxFit.cover),
                  )
                : hasNetwork
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(currentImageUrl, fit: BoxFit.cover),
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
        const SizedBox(height: 8),
        if (hasLocal || hasNetwork)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  selectedImage = null;
                  if (currentImageUrl.isNotEmpty) {
                    removeCurrentImage = true;
                  }
                });
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Зураг арилгах'),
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
                decoration: boxDecoration('Амжилт бичих', hint: 'Ж. Аймаг/сумын наадамд түрүүлсэн'),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: addAchievementFromInput,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
            child: Text('Одоогоор амжилт нэмэгдээгүй.', style: TextStyle(color: Colors.grey)),
          )
        else
          Column(
            children: List.generate(achievementControllers.length, (index) {
              final text = achievementControllers[index].text.trim();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isStallion = horseType == 'Азарга';

    return Scaffold(
      appBar: AppBar(title: const Text('Адуу засах')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(controller: horseIdController, readOnly: true, decoration: boxDecoration('ID')),
              const SizedBox(height: 14),
              TextFormField(
                controller: nameController,
                decoration: boxDecoration('Нэр'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Нэр оруулна уу' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: selectedBreed,
                items: breedOptions.map((e) => DropdownMenuItem<String>(value: e, child: Text(e))).toList(),
                decoration: boxDecoration('Үүлдэр'),
                onChanged: (v) => setState(() => selectedBreed = v),
                validator: (v) => (v == null || v.isEmpty) ? 'Үүлдэр сонгоно уу' : null,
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
                  if (isStallion && (n < 4 || n > 20)) return 'Азарганы нас 4-20 байна';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(controller: colorController, decoration: boxDecoration('Зүс')),
              const SizedBox(height: 14),
              TextFormField(controller: markController, decoration: boxDecoration('Тамга')),
              const SizedBox(height: 14),
              TextFormField(controller: fatherIdController, decoration: boxDecoration('Эцгийн ID')),
              const SizedBox(height: 14),
              TextFormField(controller: motherIdController, decoration: boxDecoration('Эхийн ID')),
              const SizedBox(height: 14),
              TextFormField(controller: descriptionController, maxLines: 3, decoration: boxDecoration('Тайлбар')),
              const SizedBox(height: 18),
              buildImagePicker(),
              const SizedBox(height: 18),
              buildAchievementsSection(),
              const SizedBox(height: 22),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: isSaving ? null : saveChanges,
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

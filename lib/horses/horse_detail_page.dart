import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/storage_helper.dart';
import '../widgets/horse_image.dart';
import 'edit_horse_page.dart';

class HorseDetailPage extends StatefulWidget {
  final String horseId;

  const HorseDetailPage({
    super.key,
    required this.horseId,
  });

  @override
  State<HorseDetailPage> createState() => _HorseDetailPageState();
}

class _HorseDetailPageState extends State<HorseDetailPage> {
  bool isDeleting = false;

  Future<void> deleteHorse(DocumentSnapshot doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Адуу устгах'),
          content: const Text('Энэ адууны бүртгэл болон зураг бүр мөсөн устах болно. Үргэлжлүүлэх үү?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Болих'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Устгах'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      setState(() => isDeleting = true);
      final data = doc.data() as Map<String, dynamic>;
      final imageUrl = (data['imageUrl'] ?? '').toString();

      await FirebaseFirestore.instance.collection('horses').doc(doc.id).delete();
      await StorageHelper.safeDeleteImage(imageUrl);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Адуу амжилттай устгагдлаа')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Устгах үед алдаа гарлаа: $e')),
      );
    } finally {
      if (mounted) setState(() => isDeleting = false);
    }
  }

  Widget infoCard({required String label, required String value, IconData? icon}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: const Color(0xFF6D5DF6)),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget buildAchievements(List achievements) {
    if (achievements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Text('Амжилт бүртгэгдээгүй', style: TextStyle(color: Colors.grey.shade600)),
      );
    }

    return Column(
      children: List.generate(achievements.length, (index) {
        final text = achievements[index].toString();
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(radius: 14, child: Text('${index + 1}')),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('horses').doc(widget.horseId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Алдаа гарлаа: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final doc = snapshot.data!;
          if (!doc.exists) {
            return Scaffold(appBar: AppBar(), body: const Center(child: Text('Адуу олдсонгүй')));
          }

          final data = doc.data() as Map<String, dynamic>;
          final horseId = (data['horseId'] ?? '').toString();
          final name = (data['name'] ?? '').toString();
          final type = (data['type'] ?? '').toString();
          final color = (data['color'] ?? '').toString();
          final mark = (data['mark'] ?? '').toString();
          final breed = (data['breed'] ?? '').toString();
          final description = (data['description'] ?? '').toString();
          final fatherId = (data['fatherId'] ?? '').toString();
          final motherId = (data['motherId'] ?? '').toString();
          final imageUrl = (data['imageUrl'] ?? '').toString();
          final age = (data['age'] ?? '').toString();
          final achievements = (data['achievements'] ?? []) as List;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Адууны profile'),
              actions: [
                IconButton(
                  tooltip: 'Засах',
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => EditHorsePage(horseDocId: doc.id)));
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Устгах',
                  onPressed: isDeleting ? null : () => deleteHorse(doc),
                  icon: isDeleting
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.delete_outline),
                ),
              ],
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  HorseImage(
                    imageUrl: imageUrl,
                    height: 220,
                    width: double.infinity,
                    borderRadius: BorderRadius.circular(24),
                    fit: BoxFit.cover,
                    iconSize: 72,
                    backgroundColor: const Color(0xFFF1F1F7),
                  ),
                  const SizedBox(height: 16),
                  Text(name.isEmpty ? '-' : name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(horseId, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  sectionTitle('Ерөнхий мэдээлэл'),
                  infoCard(label: 'Төрөл', value: type, icon: Icons.category_outlined),
                  infoCard(label: 'Нас', value: age, icon: Icons.cake_outlined),
                  infoCard(label: 'Зүс', value: color, icon: Icons.palette_outlined),
                  infoCard(label: 'Тамга', value: mark, icon: Icons.verified_outlined),
                  infoCard(label: 'Үүлдэр', value: breed, icon: Icons.pets_outlined),
                  sectionTitle('Удмын мэдээлэл'),
                  _PedigreeLookupCard(title: 'Эцэг', horseId: fatherId),
                  _PedigreeLookupCard(title: 'Эх', horseId: motherId),
                  sectionTitle('Тайлбар'),
                  infoCard(label: 'Нэмэлт тайлбар', value: description, icon: Icons.notes_outlined),
                  sectionTitle('Амжилт'),
                  buildAchievements(achievements),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PedigreeLookupCard extends StatelessWidget {
  final String title;
  final String horseId;

  const _PedigreeLookupCard({
    required this.title,
    required this.horseId,
  });

  @override
  Widget build(BuildContext context) {
    if (horseId.trim().isEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Text('$title: бүртгэлгүй', style: TextStyle(color: Colors.grey.shade600)),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('horses').doc(horseId.trim()).get(),
      builder: (context, snapshot) {
        final exists = snapshot.data?.exists ?? false;
        final data = exists ? snapshot.data!.data() as Map<String, dynamic> : null;
        final parentName = (data?['name'] ?? '').toString();
        final parentType = (data?['type'] ?? '').toString();
        final parentImage = (data?['imageUrl'] ?? '').toString();

        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: exists
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => HorseDetailPage(horseId: horseId.trim())),
                  );
                }
              : null,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                HorseImage(
                  imageUrl: parentImage,
                  width: 52,
                  height: 52,
                  borderRadius: BorderRadius.circular(14),
                  iconSize: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        exists ? (parentName.isEmpty ? horseId : '$parentName · $horseId') : horseId,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      if (exists && parentType.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(parentType, style: TextStyle(color: Colors.grey.shade600)),
                        ),
                    ],
                  ),
                ),
                Icon(
                  exists ? Icons.chevron_right_rounded : Icons.info_outline,
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

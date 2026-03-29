import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'horses/add_horse_page.dart';
import 'horses/horse_detail_page.dart';
import 'widgets/horse_image.dart';

const webClientId =
    '991491204506-e1ka3r8ac9ak34n474ra3d09jm0t9vb4.apps.googleusercontent.com';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await GoogleSignIn.instance.initialize(
    serverClientId: webClientId,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aduu App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6D5DF6),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F7FB),
        fontFamily: 'Roboto',
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loading = false;
  final Set<String> _brokenImageHandledDocs = <String>{};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedTypeFilter = 'Бүгд';


  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> signInWithGoogle() async {
  try {
    setState(() => _loading = true);

    final googleUser = await GoogleSignIn.instance.authenticate();
    if (googleUser == null) {
      // хэрэглэгч болих товч дарсан
      return;
    }

    final googleAuth = await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
      accessToken: googleAuth.accessToken,
    );

    await FirebaseAuth.instance.signInWithCredential(credential);

    if (!mounted) return;
    setState(() {});
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Алдаа: $e')),
    );
  } finally {
    if (mounted) {
      setState(() => _loading = false);
    }
  }
}

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn.instance.signOut();
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _clearBrokenImageUrl(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('horses').doc(docId).update({
        'imageUrl': '',
        'updatedAt': Timestamp.now(),
      });
    } catch (_) {
      // ignore
    }
  }

  Widget _buildHorseAvatar({
    required String docId,
    required String imageUrl,
  }) {
    if (imageUrl.trim().isEmpty) {
      _brokenImageHandledDocs.remove(docId);
    }

    return HorseImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      onBroken: imageUrl.trim().isEmpty || _brokenImageHandledDocs.contains(docId)
          ? null
          : () async {
              _brokenImageHandledDocs.add(docId);
              await _clearBrokenImageUrl(docId);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Зарим зураг олдсонгүй. Холбоос цэвэрлэгдлээ.'),
                ),
              );
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      body: SafeArea(
        child: user == null ? _buildLoginView() : _buildDashboardView(user),
      ),
    );
  }

  Widget _buildLoginView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFFEAE7FF),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.pets_rounded,
              size: 46,
              color: Color(0xFF6D5DF6),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Aduu App',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E1E2D),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Адууны бүртгэл, удмын мэдээлэл,\nзураг болон менежментийг нэг дороос.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Color(0xFF6F6F85),
            ),
          ),
          const SizedBox(height: 36),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : signInWithGoogle,
              icon: const Icon(Icons.login_rounded),
              label: Text(
                _loading ? 'Түр хүлээнэ үү...' : 'Google-ээр нэвтрэх',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: const Color(0xFF6D5DF6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE9E9F2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.security_rounded, color: Color(0xFF6D5DF6)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Таны бүртгэл Google account-аар аюулгүй нэвтэрнэ.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF55556B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildDashboardView(User user) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7FB),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Aduu App',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E1E2D),
          ),
        ),
        actions: [
          IconButton(
            onPressed: signOut,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Гарах',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showHorseTypeBottomSheet(context);
        },
        backgroundColor: const Color(0xFF6D5DF6),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Адуу нэмэх'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('horses')
            .where('owner', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Алдаа: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          final filteredDocs = docs.where((d) {
            final horse = d.data() as Map<String, dynamic>;
            final q = _searchQuery.trim().toLowerCase();
            final values = [
              (horse['name'] ?? '').toString(),
              (horse['horseId'] ?? '').toString(),
              (horse['breed'] ?? '').toString(),
              (horse['fatherId'] ?? '').toString(),
              (horse['motherId'] ?? '').toString(),
              (horse['type'] ?? '').toString(),
              (horse['color'] ?? '').toString(),
              (horse['mark'] ?? '').toString(),
            ].join(' ').toLowerCase();

            final typeOk = _selectedTypeFilter == 'Бүгд' ||
                (horse['type'] ?? '').toString() == _selectedTypeFilter;
            final searchOk = q.isEmpty || values.contains(q);
            return typeOk && searchOk;
          }).toList()
            ..sort((a, b) {
              final ad = a.data() as Map<String, dynamic>;
              final bd = b.data() as Map<String, dynamic>;
              final at = (ad['updatedAt'] ?? ad['created']) as Timestamp?;
              final bt = (bd['updatedAt'] ?? bd['created']) as Timestamp?;
              return (bt?.millisecondsSinceEpoch ?? 0).compareTo(at?.millisecondsSinceEpoch ?? 0);
            });

          final total = docs.length;
          final stallions = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['type'] == 'Азарга';
          }).length;

          final mares = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['type'] == 'Гүү';
          }).length;

          final young = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['type'] == 'Даага' || data['type'] == 'Унага';
          }).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _welcomeCard(user),
                const SizedBox(height: 16),
                const Text(
                  'Ерөнхий мэдээлэл',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Нийт адуу',
                        value: total.toString(),
                        icon: Icons.pets_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Азарга',
                        value: stallions.toString(),
                        icon: Icons.shield_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Гүү',
                        value: mares.toString(),
                        icon: Icons.favorite_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Даага / Унага',
                        value: young.toString(),
                        icon: Icons.auto_awesome_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Миний адуунууд',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Нэр, ID, үүлдэр, эцэг/эхийн ID хайх',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFE9E9F2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFE9E9F2)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Бүгд', 'Азарга', 'Гүү', 'Морь', 'Даага', 'Унага']
                      .map(
                        (type) => ChoiceChip(
                          label: Text(type),
                          selected: _selectedTypeFilter == type,
                          onSelected: (_) => setState(() => _selectedTypeFilter = type),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Нийт ${filteredDocs.length} адуу харагдаж байна',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6F6F85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (filteredDocs.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE9E9F2)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0C000000),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.inventory_2_rounded,
                          size: 46,
                          color: Color(0xFF6D5DF6),
                        ),
                        SizedBox(height: 12),
                        Text(
                          _searchQuery.isEmpty && _selectedTypeFilter == 'Бүгд' ? 'Одоохондоо адуу бүртгэгдээгүй байна' : 'Хайлтад тохирох адуу олдсонгүй',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E1E2D),
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Доорх "Адуу нэмэх" товчоор анхны бүртгэлээ үүсгээрэй.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: Color(0xFF6F6F85),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: filteredDocs.map((doc) {
                      final horse = doc.data() as Map<String, dynamic>;
                      final imageUrl = (horse['imageUrl'] ?? '').toString();

                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HorseDetailPage(horseId: doc.id),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE9E9F2)),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  color: const Color(0xFFEAE7FF),
                                  child: _buildHorseAvatar(
                                    docId: doc.id,
                                    imageUrl: imageUrl,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (horse['name'] ?? '-').toString(),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1E1E2D),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${horse['type'] ?? '-'} • ${horse['age'] ?? '-'} настай • ${horse['color'] ?? '-'}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF6F6F85),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      (horse['horseId'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A8AA0),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Color(0xFF6F6F85),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 20),
                const Text(
                  'Түр цэс',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
                const SizedBox(height: 12),
                const QuickMenuTile(
                  icon: Icons.account_tree_rounded,
                  title: 'Pedigree',
                  subtitle: 'Удмын мэдээлэл харах хэсэг',
                ),
                const SizedBox(height: 12),
                const QuickMenuTile(
                  icon: Icons.image_rounded,
                  title: 'Зураг',
                  subtitle: 'Адууны зураг upload хийх хэсэг',
                ),
                const SizedBox(height: 12),
                const QuickMenuTile(
                  icon: Icons.analytics_rounded,
                  title: 'Статистик',
                  subtitle: 'Адууны бүртгэлийн тойм мэдээлэл',
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showHorseTypeBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Адууны төрөл сонгох',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
                const SizedBox(height: 14),
                _horseTypeTile(context, 'Азарга'),
                _horseTypeTile(context, 'Гүү'),
                _horseTypeTile(context, 'Морь'),
                _horseTypeTile(context, 'Даага'),
                _horseTypeTile(context, 'Унага'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _horseTypeTile(BuildContext context, String type) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7FB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9E9F2)),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.pets_rounded,
          color: Color(0xFF6D5DF6),
        ),
        title: Text(
          type,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddHorsePage(horseType: type),
            ),
          );
        },
      ),
    );
  }

  Widget _welcomeCard(User user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D5DF6), Color(0xFF8B7CFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x226D5DF6),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Тавтай морил',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email ?? 'Хэрэглэгч',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE9E9F2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF6D5DF6), size: 26),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E1E2D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF6F6F85),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const QuickMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9E9F2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFEAE7FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF6D5DF6)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6F6F85),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF6F6F85)),
        ],
      ),
    );
  }
}
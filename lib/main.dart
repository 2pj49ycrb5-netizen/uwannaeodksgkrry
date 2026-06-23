import 'package:flutter/material.dart';
import 'package:characters/characters.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const AlternativeSchoolApp());
}

class AlternativeSchoolApp extends StatelessWidget {
  const AlternativeSchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '대안학교 갈래?',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8F6FC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B2BE0),
        ),
        useMaterial3: true,
      ),
      home: const MainPage(),
    );
  }
}

/* ---------------- 데이터 모델 ---------------- */

class School {
  final String id;
  final String name;
  final String region;
  final String address;
  final String type;
  final String description;
  final String curriculum;
  final String tuitionLevel;
  final String accreditation;
  final List<String> tags;
  final List<String> philosophyTags;

  const School({
    required this.id,
    required this.name,
    required this.region,
    required this.address,
    required this.type,
    required this.description,
    required this.curriculum,
    required this.tuitionLevel,
    required this.accreditation,
    required this.tags,
    required this.philosophyTags,
  });

  factory School.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data() ?? {};

    String readString(List<String> keys, String fallback) {
      for (final key in keys) {
        final value = data[key];

        if (value == null) continue;

        if (value is bool) {
          return value ? '등록' : '미등록';
        }

        if (value is Timestamp) {
          return value.toDate().toString();
        }

        final text = value.toString().trim();
        if (text.isNotEmpty) {
          return text;
        }
      }

      return fallback;
    }

    List<String> readStringList(List<String> keys) {
      for (final key in keys) {
        final value = data[key];

        if (value == null) continue;

        if (value is List) {
          return value
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }

        if (value is String && value.trim().isNotEmpty) {
          return value
              .split(RegExp(r'[|,/·]'))
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }
      }

      return [];
    }

    final name = readString(
      ['name', 'schoolName', 'school_name', '학교명'],
      doc.id,
    );

    final region = readString(
      ['region', 'city', 'area', 'location', '지역', '시도'],
      '지역 확인 필요',
    );

    final address = readString(
      ['address', '주소'],
      '',
    );

    final type = readString(
      ['type', 'schoolType', 'category', '유형'],
      '대안교육기관',
    );

    final description = readString(
      ['description', 'intro', 'summary', '설명'],
      '학교 설명 정보가 아직 없습니다.',
    );

    final curriculum = readString(
      ['curriculum', 'program', 'educationProgram', '교육과정'],
      '',
    );

    final tuitionLevel = readString(
      ['tuitionLevel', 'tuition', 'feeLevel', '학비'],
      '학비 확인 필요',
    );

    final accreditation = readString(
      ['accreditation', 'registered', 'registration', '인가', '등록'],
      '등록 여부 확인 필요',
    );

    final tags = readStringList(
      ['tags', 'tag', 'keywords', 'keyword', '키워드', 'curriculum'],
    );

    final philosophyTags = readStringList(
      ['philosophyTags', 'philosophy', 'educationPhilosophy', '교육철학', 'curriculum'],
    );

    return School(
      id: doc.id,
      name: name,
      region: region,
      address: address,
      type: type,
      description: description,
      curriculum: curriculum,
      tuitionLevel: tuitionLevel,
      accreditation: accreditation,
      tags: tags,
      philosophyTags: philosophyTags,
    );
  }
}

/* ---------------- Firebase 서비스 ---------------- */

class SchoolService {
  static final CollectionReference<Map<String, dynamic>> _schoolsRef =
  FirebaseFirestore.instance.collection('schools');

  static Stream<List<School>> watchSchools() {
    return _schoolsRef.snapshots().map((snapshot) {
      debugPrint('Firestore schools count: ${snapshot.docs.length}');

      final schoolList = snapshot.docs.map((doc) {
        return School.fromFirestore(doc);
      }).toList();

      schoolList.sort((a, b) => a.name.compareTo(b.name));

      return schoolList;
    });
  }

  static Future<void> updateSchool({
    required String id,
    required Map<String, dynamic> data,
  }) async {
    await _schoolsRef.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

/* ---------------- 메인 페이지 ---------------- */

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedIndex = 0;

  final pages = const [
    HomePage(),
    ReviewCommunityPage(),
    ComparePage(),
    MyPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: '후기',
          ),
          NavigationDestination(
            icon: Icon(Icons.compare_arrows_outlined),
            selectedIcon: Icon(Icons.compare_arrows),
            label: '비교',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '마이',
          ),
        ],
      ),
    );
  }
}

/* ---------------- 홈 페이지 ---------------- */

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String searchQuery = '';
  String selectedRegion = '전체';
  String selectedTuition = '전체';
  String selectedPhilosophy = '전체';

  static const List<String> regionCategories = [
    '전체',
    '서울',
    '경기',
    '부산',
    '대구',
    '인천',
    '광주',
    '대전',
    '세종',
    '강원',
    '충북',
    '충남',
    '전북',
    '전남',
    '경북',
    '경남',
  ];

  static const List<String> tuitionCategories = [
    '전체',
    '저비용',
    '중간',
    '고비용',
    '학비 확인 필요',
  ];

  static const List<String> philosophyCategories = [
    '전체',
    '프로젝트',
    '공동체',
    '발도르프',
    '예술',
    '기독교',
    '생태',
    '자기주도',
    '진로탐색',
    '인성',
    '글로벌',
    '회복',
  ];

  List<School> filterSchools(List<School> schools) {
    final query = searchQuery.trim().toLowerCase();
    final region = selectedRegion.trim().toLowerCase();
    final tuition = selectedTuition.trim().toLowerCase();
    final philosophy = selectedPhilosophy.trim().toLowerCase();

    return schools.where((school) {
      final searchableText = [
        school.name,
        school.region,
        school.address,
        school.type,
        school.description,
        school.curriculum,
        school.tuitionLevel,
        school.accreditation,
        ...school.tags,
        ...school.philosophyTags,
      ].join(' ').toLowerCase();

      final matchesSearch = query.isEmpty || searchableText.contains(query);

      final matchesRegion =
          selectedRegion == '전체' || school.region.toLowerCase().contains(region);

      final matchesTuition =
          selectedTuition == '전체' || school.tuitionLevel.toLowerCase().contains(tuition);

      final matchesPhilosophy =
          selectedPhilosophy == '전체' || searchableText.contains(philosophy);

      return matchesSearch && matchesRegion && matchesTuition && matchesPhilosophy;
    }).toList();
  }

  bool get hasActiveFilter {
    return searchQuery.trim().isNotEmpty ||
        selectedRegion != '전체' ||
        selectedTuition != '전체' ||
        selectedPhilosophy != '전체';
  }

  void resetFilters() {
    setState(() {
      searchQuery = '';
      selectedRegion = '전체';
      selectedTuition = '전체';
      selectedPhilosophy = '전체';
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<School>>(
      stream: SchoolService.watchSchools(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorPage(
            message: '학교 데이터를 불러오지 못했습니다.\nFirestore 연결과 보안 규칙을 확인해주세요.',
            detail: snapshot.error.toString(),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }

        final allSchools = snapshot.data ?? [];
        final results = filterSchools(allSchools);

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              const HeaderSection(),
              const SizedBox(height: 24),
              SearchBox(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 18),
              CategorySelector(
                selectedRegion: selectedRegion,
                selectedTuition: selectedTuition,
                selectedPhilosophy: selectedPhilosophy,
                regionCategories: regionCategories,
                tuitionCategories: tuitionCategories,
                philosophyCategories: philosophyCategories,
                onRegionSelected: (value) {
                  setState(() {
                    selectedRegion = value;
                  });
                },
                onTuitionSelected: (value) {
                  setState(() {
                    selectedTuition = value;
                  });
                },
                onPhilosophySelected: (value) {
                  setState(() {
                    selectedPhilosophy = value;
                  });
                },
                onReset: resetFilters,
              ),
              const SizedBox(height: 24),
              const FeatureSection(),
              const SizedBox(height: 28),
              Row(
                children: [
                  Text(
                    hasActiveFilter ? '검색 결과' : '추천 대안학교',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${results.length}개',
                    style: const TextStyle(
                      color: Color(0xFF5B2BE0),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (hasActiveFilter)
                Text(
                  '지역: $selectedRegion · 학비: $selectedTuition · 교육철학: $selectedPhilosophy',
                  style: const TextStyle(
                    color: Color(0xFF8A8394),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: 16),
              if (allSchools.isEmpty)
                const EmptyBox(
                  text: 'Firestore의 schools 컬렉션에 학교 데이터가 없습니다.\n먼저 schools 컬렉션에 데이터를 추가해주세요.',
                )
              else if (results.isEmpty)
                const EmptyBox(
                  text: '조건에 맞는 학교가 없습니다.\n다른 검색어나 카테고리를 선택해보세요.',
                )
              else
                ...results.map((school) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: SchoolCard(school: school),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

/* ---------------- 홈 상단 UI ---------------- */

class HeaderSection extends StatelessWidget {
  const HeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5B2BE0),
            Color(0xFF8F6CFF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '대안학교 갈래?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Firebase에 저장된 대안학교 정보를 불러와\n지역·학비·교육철학별로 탐색해보세요.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeaderBadge(text: 'Firestore DB'),
              HeaderBadge(text: '맞춤 탐색'),
              HeaderBadge(text: '후기 커뮤니티'),
            ],
          ),
        ],
      ),
    );
  }
}

class HeaderBadge extends StatelessWidget {
  final String text;

  const HeaderBadge({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

/* ---------------- 검색창 ---------------- */

class SearchBox extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const SearchBox({
    super.key,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: '학교명, 지역, 교육 방식 검색',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/* ---------------- 카테고리 UI ---------------- */

class CategorySelector extends StatelessWidget {
  final String selectedRegion;
  final String selectedTuition;
  final String selectedPhilosophy;
  final List<String> regionCategories;
  final List<String> tuitionCategories;
  final List<String> philosophyCategories;
  final ValueChanged<String> onRegionSelected;
  final ValueChanged<String> onTuitionSelected;
  final ValueChanged<String> onPhilosophySelected;
  final VoidCallback onReset;

  const CategorySelector({
    super.key,
    required this.selectedRegion,
    required this.selectedTuition,
    required this.selectedPhilosophy,
    required this.regionCategories,
    required this.tuitionCategories,
    required this.philosophyCategories,
    required this.onRegionSelected,
    required this.onTuitionSelected,
    required this.onPhilosophySelected,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE5DFF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.tune,
                  color: Color(0xFF5B2BE0),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '맞춤 카테고리 탐색',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      '지역, 학비, 교육철학을 조합해 찾아보세요.',
                      style: TextStyle(
                        color: Color(0xFF8A8394),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onReset,
                child: const Text('초기화'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          CategoryGroup(
            icon: Icons.location_on_outlined,
            title: '지역별',
            description: '학교가 위치한 지역으로 찾기',
            categories: regionCategories,
            selectedValue: selectedRegion,
            onSelected: onRegionSelected,
          ),
          const SizedBox(height: 18),
          CategoryGroup(
            icon: Icons.payments_outlined,
            title: '학교 학비별',
            description: '예산에 맞는 학교 찾기',
            categories: tuitionCategories,
            selectedValue: selectedTuition,
            onSelected: onTuitionSelected,
          ),
          const SizedBox(height: 18),
          CategoryGroup(
            icon: Icons.psychology_alt_outlined,
            title: '학교 교육철학별',
            description: '배움의 방식과 가치관으로 찾기',
            categories: philosophyCategories,
            selectedValue: selectedPhilosophy,
            onSelected: onPhilosophySelected,
          ),
        ],
      ),
    );
  }
}

class CategoryGroup extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final List<String> categories;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  const CategoryGroup({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.categories,
    required this.selectedValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFAFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFEDE7F6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF5B2BE0), size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF8A8394),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                final selected = selectedValue == category;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    label: Text(category),
                    onSelected: (_) {
                      onSelected(category);
                    },
                    selectedColor: const Color(0xFF5B2BE0),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF5B2BE0)
                          : const Color(0xFFE5DFF2),
                    ),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF5F586B),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------------- 기능 카드 ---------------- */

class FeatureSection extends StatelessWidget {
  const FeatureSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: FeatureCard(
            icon: Icons.cloud_done,
            title: 'DB 연동',
            description: 'Firebase에서\n실시간 불러오기',
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: FeatureCard(
            icon: Icons.tune,
            title: '맞춤 탐색',
            description: '지역·학비·철학\n조건별 검색',
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: FeatureCard(
            icon: Icons.forum,
            title: '후기',
            description: '학생 경험 기반\n정보 확인',
          ),
        ),
      ],
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: const Color(0xFF5B2BE0),
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF7A7285),
              fontWeight: FontWeight.w600,
              height: 1.35,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------------- 학교 카드 ---------------- */

class SchoolCard extends StatelessWidget {
  final School school;

  const SchoolCard({
    super.key,
    required this.school,
  });

  @override
  Widget build(BuildContext context) {
    final visibleTags = [
      school.tuitionLevel,
      school.accreditation,
      ...school.philosophyTags,
      ...school.tags,
    ].where((tag) => tag.trim().isNotEmpty).toSet().toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFE5DFF2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            school.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${school.region} · ${school.type}',
            style: const TextStyle(
              color: Color(0xFF5F586B),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (school.address.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              school.address,
              style: const TextStyle(
                color: Color(0xFF8A8394),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '학비 구간: ${school.tuitionLevel}',
            style: const TextStyle(
              color: Color(0xFF5B2BE0),
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            school.description,
            style: const TextStyle(
              height: 1.5,
              color: Color(0xFF4D4658),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (school.curriculum.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '교육과정: ${school.curriculum}',
              style: const TextStyle(
                height: 1.45,
                color: Color(0xFF5F586B),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: visibleTags.map((tag) {
              return TagChip(text: tag);
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  final String text;

  const TagChip({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F0FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '#$text',
        style: const TextStyle(
          color: Color(0xFF5B2BE0),
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

/* ---------------- 후기 커뮤니티 ---------------- */

class Review {
  final String schoolName;
  final String writer;
  final double rating;
  final String content;
  final List<String> tags;
  final String createdAt;

  const Review({
    required this.schoolName,
    required this.writer,
    required this.rating,
    required this.content,
    required this.tags,
    required this.createdAt,
  });
}

class ReviewCommunityPage extends StatefulWidget {
  const ReviewCommunityPage({super.key});

  @override
  State<ReviewCommunityPage> createState() => _ReviewCommunityPageState();
}

class _ReviewCommunityPageState extends State<ReviewCommunityPage> {
  final List<Review> reviews = [
    const Review(
      schoolName: '고양자유학교',
      writer: '숲터 재학생',
      rating: 4.5,
      content: '자유롭기만 한 학교라기보다는 스스로 선택하고 책임지는 법을 배우는 학교에 가까웠어요.',
      tags: ['공동체', '진로탐색', '자립'],
      createdAt: '2026.06.23',
    ),
    const Review(
      schoolName: '거꾸로캠퍼스',
      writer: '재학생',
      rating: 4.7,
      content: '프로젝트 중심으로 배우는 점이 좋았어요. 직접 문제를 찾고 해결하는 경험이 많았습니다.',
      tags: ['프로젝트', '자기주도', '협업'],
      createdAt: '2026.06.20',
    ),
  ];

  void addReview(Review review) {
    setState(() {
      reviews.insert(0, review);
    });
  }

  void openReviewDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AddReviewDialog(onSubmit: addReview);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FC),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openReviewDialog,
        backgroundColor: const Color(0xFF5B2BE0),
        icon: const Icon(Icons.edit, color: Colors.white),
        label: const Text(
          '후기 작성',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            const PageTitle(
              icon: Icons.forum,
              title: '후기 커뮤니티',
              description: '재학생, 졸업생, 학부모가 직접 남긴 경험을 확인해보세요.',
            ),
            const SizedBox(height: 22),
            Text(
              '전체 후기 ${reviews.length}개',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            ...reviews.map((review) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ReviewCard(review: review),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class ReviewCard extends StatelessWidget {
  final Review review;

  const ReviewCard({
    super.key,
    required this.review,
  });

  @override
  Widget build(BuildContext context) {
    final avatarText = review.writer.characters.isEmpty
        ? '?'
        : review.writer.characters.first;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFE5DFF2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFF4F0FF),
                child: Text(
                  avatarText,
                  style: const TextStyle(
                    color: Color(0xFF5B2BE0),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${review.schoolName}\n${review.writer} · ${review.createdAt}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.star,
                    color: Color(0xFFFFB800),
                    size: 18,
                  ),
                  Text(
                    review.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            review.content,
            style: const TextStyle(
              height: 1.5,
              color: Color(0xFF4D4658),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: review.tags.map((tag) {
              return TagChip(text: tag);
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class AddReviewDialog extends StatefulWidget {
  final ValueChanged<Review> onSubmit;

  const AddReviewDialog({
    super.key,
    required this.onSubmit,
  });

  @override
  State<AddReviewDialog> createState() => _AddReviewDialogState();
}

class _AddReviewDialogState extends State<AddReviewDialog> {
  final schoolController = TextEditingController();
  final writerController = TextEditingController();
  final contentController = TextEditingController();

  double rating = 4.0;
  String selectedTag = '공동체';

  final List<String> tagOptions = [
    '공동체',
    '진로탐색',
    '프로젝트',
    '예술',
    '발도르프',
    '자기주도',
    '입시',
    '생활규칙',
  ];

  @override
  void dispose() {
    schoolController.dispose();
    writerController.dispose();
    contentController.dispose();
    super.dispose();
  }

  void submit() {
    if (schoolController.text.trim().isEmpty ||
        writerController.text.trim().isEmpty ||
        contentController.text.trim().isEmpty) {
      return;
    }

    final review = Review(
      schoolName: schoolController.text.trim(),
      writer: writerController.text.trim(),
      rating: rating,
      content: contentController.text.trim(),
      tags: [selectedTag],
      createdAt: '오늘',
    );

    widget.onSubmit(review);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        '후기 작성',
        style: TextStyle(
          fontWeight: FontWeight.w900,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: schoolController,
              decoration: const InputDecoration(
                labelText: '학교명',
              ),
            ),
            TextField(
              controller: writerController,
              decoration: const InputDecoration(
                labelText: '작성자',
              ),
            ),
            TextField(
              controller: contentController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '후기 내용',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('평점'),
                Expanded(
                  child: Slider(
                    value: rating,
                    min: 1,
                    max: 5,
                    divisions: 8,
                    label: rating.toStringAsFixed(1),
                    onChanged: (value) {
                      setState(() {
                        rating = value;
                      });
                    },
                  ),
                ),
                Text(rating.toStringAsFixed(1)),
              ],
            ),
            DropdownButtonFormField<String>(
              value: selectedTag,
              decoration: const InputDecoration(
                labelText: '후기 태그',
              ),
              items: tagOptions.map((tag) {
                return DropdownMenuItem(
                  value: tag,
                  child: Text(tag),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  selectedTag = value;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: submit,
          child: const Text('등록'),
        ),
      ],
    );
  }
}

/* ---------------- 비교 페이지 ---------------- */

class ComparePage extends StatelessWidget {
  const ComparePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 100),
        child: Column(
          children: [
            PageTitle(
              icon: Icons.compare_arrows,
              title: '학교 비교',
              description: '관심 있는 학교들의 특징을 한눈에 비교해보세요.',
            ),
            SizedBox(height: 20),
            EmptyBox(
              text: '아직 비교 기능은 MVP 단계입니다.\n다음 단계에서 학교 선택 비교 기능을 연결할 수 있습니다.',
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------------- 마이 페이지 ---------------- */

class MyPage extends StatelessWidget {
  const MyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 100),
        child: Column(
          children: [
            PageTitle(
              icon: Icons.person,
              title: '마이페이지',
              description: '관심 학교, 작성 후기, 추천 결과를 모아볼 수 있습니다.',
            ),
            SizedBox(height: 20),
            EmptyBox(
              text: '마이페이지는 추후 로그인 기능과 함께 확장할 수 있습니다.',
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------------- 상태 페이지 ---------------- */

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class ErrorPage extends StatelessWidget {
  final String message;
  final String detail;

  const ErrorPage({
    super.key,
    required this.message,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: EmptyBox(
          text: '$message\n\n오류 내용:\n$detail',
        ),
      ),
    );
  }
}

/* ---------------- 공통 UI ---------------- */

class PageTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const PageTitle({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF5B2BE0),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 34,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyBox extends StatelessWidget {
  final String text;

  const EmptyBox({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE5DFF2),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF5F586B),
          height: 1.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}